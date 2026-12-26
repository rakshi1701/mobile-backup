#!/usr/bin/env python3
"""Native Ubuntu GTK3 + WebKit2 window wrapper for Phone Backup (USB)."""

import argparse
import os
import signal
import subprocess
import sys
import urllib.parse
import urllib.request

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("GdkPixbuf", "2.0")
gi.require_version("WebKit2", "4.0")
from gi.repository import GdkPixbuf, GLib, Gtk, WebKit2


class PhoneBackupWindow:
    def __init__(self, binary_cmd, icon_path=None):
        self.binary_cmd = binary_cmd
        self.icon_path = icon_path
        self.proc = None
        self.launch_url = None
        self.base_origin = None
        self.token = None
        self._closing = False

        GLib.set_prgname("phonebackup-usb")
        GLib.set_application_name("Phone Backup (USB)")

        self.window = Gtk.Window(title="Phone Backup (USB)")
        self.window.set_default_size(1180, 780)
        self.window.set_position(Gtk.WindowPosition.CENTER)
        if icon_path and os.path.isfile(icon_path):
            try:
                pixbuf = GdkPixbuf.Pixbuf.new_from_file(icon_path)
                self.window.set_icon(pixbuf)
            except Exception:
                pass

        context = WebKit2.WebContext.get_default()
        context.connect("download-started", self._on_download_started)

        self.webview = WebKit2.WebView.new_with_context(context)
        settings = self.webview.get_settings()
        settings.set_enable_javascript(True)
        settings.set_enable_media(True)
        settings.set_enable_media_stream(False)
        settings.set_enable_developer_extras(False)
        if hasattr(settings, "set_media_playback_allows_inline"):
            settings.set_media_playback_allows_inline(True)
        if hasattr(settings, "set_media_playback_requires_user_gesture"):
            settings.set_media_playback_requires_user_gesture(False)

        self.webview.connect("decide-policy", self._on_decide_policy)
        self.webview.connect("close", lambda _v: self._request_close())
        self.window.connect("delete-event", self._on_delete_event)

        # Native bottom download progress bar for single-file downloads.
        root_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        root_box.pack_start(self.webview, True, True, 0)

        self.download_bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        self.download_bar.set_margin_start(12)
        self.download_bar.set_margin_end(12)
        self.download_bar.set_margin_top(6)
        self.download_bar.set_margin_bottom(6)
        self.download_label = Gtk.Label(label="")
        self.download_label.set_ellipsize(3)  # Pango.EllipsizeMode.END
        self.download_progress = Gtk.ProgressBar()
        self.download_progress.set_show_text(True)
        self.download_cancel_btn = Gtk.Button(label="Cancel")
        self._active_download = None
        self.download_cancel_btn.connect("clicked", self._on_cancel_download)

        self.download_bar.pack_start(self.download_label, False, False, 0)
        self.download_bar.pack_start(self.download_progress, True, True, 0)
        self.download_bar.pack_start(self.download_cancel_btn, False, False, 0)
        self.download_bar.set_no_show_all(True)
        self._hide_timer_id = None
        root_box.pack_start(self.download_bar, False, False, 0)

        self.window.add(root_box)

    def start_backend(self):
        self.proc = subprocess.Popen(
            self.binary_cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        prefix = "Phone Backup (USB) running at: "
        while True:
            line = self.proc.stdout.readline()
            if not line:
                err = self.proc.stderr.read().strip()
                raise RuntimeError(err or "Backend exited before starting.")
            line = line.strip()
            if line.startswith(prefix):
                self.launch_url = line[len(prefix):].strip()
                break

        parsed = urllib.parse.urlparse(self.launch_url)
        self.base_origin = f"{parsed.scheme}://{parsed.netloc}"
        qs = urllib.parse.parse_qs(parsed.query)
        self.token = (qs.get("token") or [""])[0]

        self.webview.load_uri(self.launch_url)
        GLib.timeout_add(400, self._check_backend_alive)

    def _check_backend_alive(self):
        if self._closing:
            return False
        if self.proc is not None and self.proc.poll() is not None:
            self._closing = True
            Gtk.main_quit()
            return False
        return True

    def _on_decide_policy(self, _webview, decision, decision_type):
        if decision_type == WebKit2.PolicyDecisionType.NAVIGATION_ACTION:
            nav = decision.get_navigation_action()
            uri = nav.get_request().get_uri()
            if self.base_origin and not uri.startswith(self.base_origin + "/"):
                decision.ignore()
                return True
        elif decision_type == WebKit2.PolicyDecisionType.RESPONSE:
            if not decision.is_mime_type_supported():
                decision.download()
                return True
        return False

    def _on_cancel_download(self, _btn):
        if self._active_download is not None:
            self._active_download.cancel()

    def _hide_download_bar(self):
        self._hide_timer_id = None
        self.download_bar.hide()
        return False

    def _schedule_hide_download_bar(self, delay_ms):
        if self._hide_timer_id is not None:
            GLib.source_remove(self._hide_timer_id)
        self._hide_timer_id = GLib.timeout_add(delay_ms, self._hide_download_bar)

    def _on_download_started(self, _context, download):
        download.connect("decide-destination", self._on_decide_destination)
        download.connect("notify::estimated-progress", self._on_download_progress)
        download.connect("finished", self._on_download_finished)
        download.connect("failed", self._on_download_failed)

    def _on_download_progress(self, download, _param):
        pct = max(0.0, min(1.0, download.get_estimated_progress()))
        self.download_progress.set_fraction(pct)
        self.download_progress.set_text(f"{int(round(pct * 100))}%")

    def _on_download_finished(self, download):
        if self._active_download is download:
            self._active_download = None
        self.download_progress.set_fraction(1.0)
        self.download_progress.set_text("Done")
        self.download_cancel_btn.set_sensitive(False)
        self._schedule_hide_download_bar(2500)

    def _on_download_failed(self, download, error):
        if self._active_download is download:
            self._active_download = None
        msg = error.message if error is not None else "failed"
        self.download_label.set_text(f"Download cancelled/failed: {msg}")
        self.download_cancel_btn.set_sensitive(False)
        self._schedule_hide_download_bar(3500)

    def _on_decide_destination(self, download, suggested_filename):
        dialog = Gtk.FileChooserDialog(
            title="Save File",
            parent=self.window,
            action=Gtk.FileChooserAction.SAVE,
        )
        dialog.add_buttons(
            Gtk.STOCK_CANCEL,
            Gtk.ResponseType.CANCEL,
            Gtk.STOCK_SAVE,
            Gtk.ResponseType.ACCEPT,
        )
        dialog.set_do_overwrite_confirmation(True)
        downloads_dir = os.path.expanduser("~/Downloads")
        if os.path.isdir(downloads_dir):
            dialog.set_current_folder(downloads_dir)
        dialog.set_current_name(suggested_filename or "download")

        response = dialog.run()
        dest_path = dialog.get_filename() if response == Gtk.ResponseType.ACCEPT else None
        dialog.destroy()

        if dest_path:
            dest_uri = GLib.filename_to_uri(dest_path, None)
            if self._hide_timer_id is not None:
                GLib.source_remove(self._hide_timer_id)
                self._hide_timer_id = None
            self._active_download = download
            self.download_label.set_text(f"Downloading: {os.path.basename(dest_path)}")
            self.download_progress.set_fraction(0.0)
            self.download_progress.set_text("0%")
            self.download_cancel_btn.set_sensitive(True)
            self.download_bar.set_no_show_all(False)
            self.download_bar.show_all()
            download.set_destination(dest_uri)
            return True
        download.cancel()
        return True

    def _on_delete_event(self, _window, _event):
        self._request_close()
        return True

    def _request_close(self):
        if self._closing:
            return
        self._closing = True
        self.shutdown_backend()
        Gtk.main_quit()

    def shutdown_backend(self):
        if self.proc is None or self.proc.poll() is not None:
            return
        if self.base_origin and self.token:
            try:
                req = urllib.request.Request(
                    f"{self.base_origin}/api/shutdown",
                    data=b"{}",
                    headers={
                        "X-Session-Token": self.token,
                        "Content-Type": "application/json",
                    },
                    method="POST",
                )
                with urllib.request.urlopen(req, timeout=1.5):
                    pass
            except Exception:
                pass
        try:
            self.proc.wait(timeout=1.5)
        except subprocess.TimeoutExpired:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=1.5)
            except subprocess.TimeoutExpired:
                self.proc.kill()

    def run(self):
        self.start_backend()
        self.window.show_all()
        Gtk.main()


def show_error_dialog(message):
    try:
        dialog = Gtk.MessageDialog(
            flags=0,
            message_type=Gtk.MessageType.ERROR,
            buttons=Gtk.ButtonsType.CLOSE,
            text="Phone Backup (USB) could not start",
        )
        dialog.format_secondary_text(message)
        dialog.run()
        dialog.destroy()
    except Exception:
        print(f"Error: {message}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description="Phone Backup (USB) desktop app")
    parser.add_argument("--binary", required=True, help="Path to desktop-backup executable")
    parser.add_argument("--icon", help="Path to SVG/PNG icon file")
    args = parser.parse_args()

    if not os.path.isfile(args.binary) or not os.access(args.binary, os.X_OK):
        show_error_dialog(f"Backend executable not found: {args.binary}")
        sys.exit(1)

    app = PhoneBackupWindow([args.binary, "ui"], icon_path=args.icon)

    def handle_signal(_sig, _frame):
        app._request_close()

    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGTERM, handle_signal)

    try:
        app.run()
    except Exception as exc:
        app.shutdown_backend()
        show_error_dialog(str(exc))
        sys.exit(1)


if __name__ == "__main__":
    main()
