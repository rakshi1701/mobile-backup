using System.Text;
using System.Text.Json;
using MediaDevices;

// Strictly read-only Windows Portable Devices (WPD) helper for Phone Backup (USB).
// Commands:
//   mtp_helper devices
//   mtp_helper list   --device <base64url-id> --path <remote-path>
//   mtp_helper stat   --device <base64url-id> --path <remote-path>
//   mtp_helper stream --device <base64url-id> --path <remote-path> [--start N] [--end M]

static string EncodeKey(string deviceId)
{
    var b64 = Convert.ToBase64String(Encoding.UTF8.GetBytes(deviceId));
    return b64.TrimEnd('=').Replace('+', '-').Replace('/', '_');
}

static string? GetFlag(string[] args, string name)
{
    for (int i = 0; i < args.Length - 1; i++)
    {
        if (args[i] == name) return args[i + 1];
    }
    return null;
}

static MediaDevice? FindDevice(string deviceKey)
{
    foreach (var d in MediaDevice.GetDevices())
    {
        if (EncodeKey(d.DeviceId) == deviceKey)
        {
            return d;
        }
        d.Dispose();
    }
    return null;
}

static long ToUnixMs(DateTime? dt)
{
    if (dt == null) return 0;
    try
    {
        var utc = dt.Value.Kind == DateTimeKind.Unspecified
            ? DateTime.SpecifyKind(dt.Value, DateTimeKind.Local).ToUniversalTime()
            : dt.Value.ToUniversalTime();
        return new DateTimeOffset(utc).ToUnixTimeMilliseconds();
    }
    catch
    {
        return 0;
    }
}

try
{
    if (args.Length == 0)
    {
        Console.Error.WriteLine("Usage: mtp_helper <devices|list|stat|stream> [...]");
        return 64;
    }

    var cmd = args[0];
    if (cmd == "devices")
    {
        var output = new List<object>();
        foreach (var device in MediaDevice.GetDevices())
        {
            using (device)
            {
                var roots = new List<string>();
                try
                {
                    device.Connect();
                    var root = device.GetRootDirectory();
                    foreach (var dir in root.EnumerateDirectories())
                    {
                        if (!string.IsNullOrEmpty(dir.Name))
                        {
                            roots.Add(dir.Name);
                        }
                    }
                    device.Disconnect();
                }
                catch
                {
                    // Phone may still be locked or waiting for "File Transfer" permission.
                }
                roots.Sort(StringComparer.OrdinalIgnoreCase);
                var friendly = string.IsNullOrWhiteSpace(device.FriendlyName)
                    ? (string.IsNullOrWhiteSpace(device.Description) ? "Android Device" : device.Description)
                    : device.FriendlyName;

                output.Add(new
                {
                    id = EncodeKey(device.DeviceId),
                    name = friendly,
                    storageRoots = roots,
                });
            }
        }
        Console.OutputEncoding = Encoding.UTF8;
        Console.WriteLine(JsonSerializer.Serialize(output));
        return 0;
    }

    var deviceKey = GetFlag(args, "--device");
    var remotePath = GetFlag(args, "--path");
    if (string.IsNullOrEmpty(deviceKey) || string.IsNullOrEmpty(remotePath))
    {
        Console.Error.WriteLine("Missing --device or --path");
        return 64;
    }

    using var target = FindDevice(deviceKey);
    if (target == null)
    {
        Console.Error.WriteLine($"Device not found: {deviceKey}");
        return 2;
    }

    target.Connect();
    try
    {
        if (cmd == "list")
        {
            var dirInfo = target.GetDirectoryInfo(remotePath);
            var entries = new List<object>();
            foreach (var sub in dirInfo.EnumerateDirectories())
            {
                entries.Add(new
                {
                    name = sub.Name,
                    path = sub.FullName,
                    isDir = true,
                    size = 0L,
                    modifiedMs = ToUnixMs(sub.LastWriteTime),
                });
            }
            foreach (var file in dirInfo.EnumerateFiles())
            {
                entries.Add(new
                {
                    name = file.Name,
                    path = file.FullName,
                    isDir = false,
                    size = unchecked((long)file.Length),
                    modifiedMs = ToUnixMs(file.LastWriteTime),
                });
            }
            Console.OutputEncoding = Encoding.UTF8;
            Console.WriteLine(JsonSerializer.Serialize(entries));
            return 0;
        }

        if (cmd == "stat")
        {
            var fileInfo = target.GetFileInfo(remotePath);
            Console.OutputEncoding = Encoding.UTF8;
            Console.WriteLine(JsonSerializer.Serialize(new
            {
                size = unchecked((long)fileInfo.Length),
                modifiedMs = ToUnixMs(fileInfo.LastWriteTime),
            }));
            return 0;
        }

        if (cmd == "stream")
        {
            long start = long.TryParse(GetFlag(args, "--start"), out var s) ? Math.Max(0, s) : 0;
            long? end = long.TryParse(GetFlag(args, "--end"), out var e) ? e : null;

            using var stdout = Console.OpenStandardOutput();
            using var slicer = new SliceStream(stdout, start, end);
            try
            {
                target.DownloadFile(remotePath, slicer);
            }
            catch (SliceCompleteException)
            {
                // Stopped early as soon as [start, end) was written.
            }
            stdout.Flush();
            return 0;
        }

        Console.Error.WriteLine($"Unknown command: {cmd}");
        return 64;
    }
    finally
    {
        try { target.Disconnect(); } catch { }
    }
}
catch (Exception ex)
{
    Console.Error.WriteLine(ex.Message);
    return 1;
}

internal sealed class SliceCompleteException : Exception { }

/// Write-only stream wrapper that forwards only bytes in [start, end) to stdout.
internal sealed class SliceStream : Stream
{
    private readonly Stream _target;
    private readonly long _start;
    private readonly long? _end;
    private long _pos;

    public SliceStream(Stream target, long start, long? end)
    {
        _target = target;
        _start = start;
        _end = end;
    }

    public override bool CanRead => false;
    public override bool CanSeek => false;
    public override bool CanWrite => true;
    public override long Length => throw new NotSupportedException();
    public override long Position
    {
        get => _pos;
        set => throw new NotSupportedException();
    }

    public override void Flush() => _target.Flush();
    public override int Read(byte[] buffer, int offset, int count) => throw new NotSupportedException();
    public override long Seek(long offset, SeekOrigin origin) => throw new NotSupportedException();
    public override void SetLength(long value) => throw new NotSupportedException();

    public override void Write(byte[] buffer, int offset, int count)
    {
        if (count <= 0) return;
        long chunkStart = _pos;
        long chunkEnd = _pos + count;
        _pos = chunkEnd;

        if (_end.HasValue && chunkStart >= _end.Value)
        {
            throw new SliceCompleteException();
        }
        if (chunkEnd <= _start)
        {
            return;
        }

        long writeStart = Math.Max(chunkStart, _start);
        long writeEnd = _end.HasValue ? Math.Min(chunkEnd, _end.Value) : chunkEnd;
        int sliceOffset = offset + (int)(writeStart - chunkStart);
        int sliceCount = (int)(writeEnd - writeStart);

        if (sliceCount > 0)
        {
            _target.Write(buffer, sliceOffset, sliceCount);
        }
        if (_end.HasValue && writeEnd >= _end.Value)
        {
            throw new SliceCompleteException();
        }
    }
}
