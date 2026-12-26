# Phone Backup (USB) — Desktop Workspace

Native **Ubuntu** (GTK3 + WebKit2) and **Windows** (WebView2 standalone `.exe` + WPD/MTP) desktop app powered by a strictly read-only Dart backend for USB/MTP Android backups. No Android app install, no Chrome, and no terminal required during daily use.

## How it works
1. Connect your Android phone to Ubuntu or Windows via USB, unlock it, and grant **File Transfer (MTP)** permission.
2. Open **Phone Backup (USB)** from Ubuntu's Applications menu or Windows Start Menu.
3. The app opens in its **own native desktop window** and detects your connected phone (Ubuntu GVFS MTP `/run/user/<uid>/gvfs/mtp:*`, or Windows Portable Devices via `mtp_helper.exe`).
4. Click **Scan Phone**. Files are read **strictly read-only** and separated into **Images**, **Videos**, **Documents**, **Contacts** (`.vcf`/`.vcard`), **Audio**, and **Other**.
5. Browse in **Grid** or **List** view, click any item to preview/play it in the floating PiP popup, and select what to back up.
6. Choose a destination folder and click **Start Backup**. Files are copied safely to temp files, flushed (`fsync`), optionally re-read and verified with SHA-256, never overwrite differing files, and recorded in `manifest.json` (`core` v1 format).
7. Closing the window cleanly shuts down the backend process.

> **Note:** Android does not expose the live Contacts database over USB/MTP. Export contacts once from the phone's Contacts app as `.vcf` so they show up under **Contacts**.

## Install on Ubuntu (`.deb` / `apt`, no `git clone` needed)

Download from [GitHub Releases](https://github.com/rakshi1701/mobile-backup/releases) and install with `apt` (automatically installs GTK3, WebKit2, GStreamer video codecs including `gstreamer1.0-libav`, and `zenity`):
```bash
curl -LO https://github.com/rakshi1701/mobile-backup/releases/download/v0.1.0/phonebackup-usb_0.1.0_amd64.deb
sudo apt install ./phonebackup-usb_0.1.0_amd64.deb
```

Uninstall:
```bash
sudo apt remove phonebackup-usb
```

*(Local dev launcher without `sudo`: `./desktop-backup/linux/install.sh` and `./desktop-backup/linux/install.sh --uninstall`.)*

## Install on Windows (Standalone `.exe`, no `git clone` needed)

Download **`PhoneBackupUSB-Setup-0.1.0.exe`** from [GitHub Releases](https://github.com/rakshi1701/mobile-backup/releases) and run the installer.

- Native **WebView2** desktop window (built-in MP4/H.264 video and PDF playback — no Chrome required)
- Built-in **Windows Portable Devices (WPD / MTP)** helper (`mtp_helper.exe`) for direct USB Android scanning
- Uninstall anytime from **Windows Settings → Apps → Installed apps → Phone Backup (USB) → Uninstall**

## Automated Builds (GitHub Actions)

[`.github/workflows/release.yml`](../.github/workflows/release.yml) automatically builds and uploads both **`phonebackup-usb_<ver>_amd64.deb`** and **`PhoneBackupUSB-Setup-<ver>.exe`** whenever you push a `v*` tag (or run it manually via **Actions → Run workflow**).

## Local Build & Test (Ubuntu)
```bash
cd desktop-backup
/opt/flutter/bin/dart pub get --offline
/opt/flutter/bin/dart analyze
/opt/flutter/bin/dart test
/opt/flutter/bin/dart compile exe bin/desktop_backup.dart -o build/desktop-backup
./linux/build-deb.sh 0.1.0
```
