using System.Diagnostics;
using System.Net.Http;
using System.Text;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace PhoneBackupApp;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        ApplicationConfiguration.Initialize();
        Application.Run(new MainForm());
    }
}

internal sealed class MainForm : Form
{
    private readonly WebView2 _webView = new() { Dock = DockStyle.Fill };
    private Process? _backend;
    private string? _launchUrl;
    private string? _baseOrigin;
    private string? _token;
    private bool _closing;

    public MainForm()
    {
        Text = "Phone Backup (USB)";
        Width = 1180;
        Height = 780;
        StartPosition = FormStartPosition.CenterScreen;
        Controls.Add(_webView);

        Load += async (_, _) => await InitializeAsync();
        FormClosing += (_, _) => ShutdownBackend();
    }

    private async Task InitializeAsync()
    {
        var baseDir = AppContext.BaseDirectory;
        var backendExe = Path.Combine(baseDir, "desktop-backup.exe");
        if (!File.Exists(backendExe))
        {
            MessageBox.Show(
                $"Backend executable not found:\n{backendExe}",
                "Phone Backup (USB)",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            Close();
            return;
        }

        try
        {
            StartBackend(backendExe);
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                $"Could not start Phone Backup backend:\n{ex.Message}",
                "Phone Backup (USB)",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            Close();
            return;
        }

        try
        {
            await _webView.EnsureCoreWebView2Async(null);
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Microsoft Edge WebView2 Runtime is required to display the app window.\n"
                    + "Install it from: https://developer.microsoft.com/microsoft-edge/webview2/\n\n"
                    + ex.Message,
                "Phone Backup (USB)",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            ShutdownBackend();
            Close();
            return;
        }

        var core = _webView.CoreWebView2;
        core.Settings.AreDevToolsEnabled = false;
        core.Settings.IsStatusBarEnabled = false;
        core.NavigationStarting += (_, e) =>
        {
            if (_baseOrigin != null && !e.Uri.StartsWith(_baseOrigin + "/", StringComparison.OrdinalIgnoreCase))
            {
                e.Cancel = true;
            }
        };
        core.WindowCloseRequested += (_, _) => Close();
        core.Navigate(_launchUrl!);

        _ = MonitorBackendAsync();
    }

    private void StartBackend(string backendExe)
    {
        _backend = new Process
        {
            StartInfo = new ProcessStartInfo
            {
                FileName = backendExe,
                Arguments = "ui",
                UseShellExecute = false,
                CreateNoWindow = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                StandardOutputEncoding = Encoding.UTF8,
                StandardErrorEncoding = Encoding.UTF8,
            },
        };
        _backend.Start();

        const string prefix = "Phone Backup (USB) running at: ";
        while (true)
        {
            var line = _backend.StandardOutput.ReadLine();
            if (line == null)
            {
                var err = _backend.StandardError.ReadToEnd().Trim();
                throw new InvalidOperationException(
                    string.IsNullOrEmpty(err) ? "Backend exited before starting." : err
                );
            }
            if (line.StartsWith(prefix, StringComparison.Ordinal))
            {
                _launchUrl = line[prefix.Length..].Trim();
                break;
            }
        }

        var uri = new Uri(_launchUrl);
        _baseOrigin = $"{uri.Scheme}://{uri.Authority}";
        var query = uri.Query.TrimStart('?').Split('&', StringSplitOptions.RemoveEmptyEntries);
        foreach (var pair in query)
        {
            var kv = pair.Split('=', 2);
            if (kv.Length == 2 && kv[0] == "token")
            {
                _token = Uri.UnescapeDataString(kv[1]);
                break;
            }
        }
    }

    private async Task MonitorBackendAsync()
    {
        if (_backend == null) return;
        try
        {
            await _backend.WaitForExitAsync();
            if (!_closing && IsHandleCreated)
            {
                BeginInvoke(Close);
            }
        }
        catch
        {
            // Ignore shutdown races.
        }
    }

    private void ShutdownBackend()
    {
        if (_closing) return;
        _closing = true;

        var proc = _backend;
        if (proc == null || proc.HasExited) return;

        if (_baseOrigin != null && !string.IsNullOrEmpty(_token))
        {
            try
            {
                using var client = new HttpClient { Timeout = TimeSpan.FromMilliseconds(1200) };
                using var req = new HttpRequestMessage(HttpMethod.Post, $"{_baseOrigin}/api/shutdown");
                req.Headers.Add("X-Session-Token", _token);
                req.Content = new StringContent("{}", Encoding.UTF8, "application/json");
                client.Send(req);
            }
            catch
            {
                // Ignore if already closing.
            }
        }

        try
        {
            if (!proc.WaitForExit(1500))
            {
                proc.Kill(entireProcessTree: true);
            }
        }
        catch
        {
            // Ignore termination races.
        }
    }
}
