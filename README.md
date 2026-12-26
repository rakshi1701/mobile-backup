# mobile-backup

A read-only Android phone backup toolkit designed to safely scan, categorize, preview, back up, and verify phone media without ever modifying or deleting source files.

## What's Inside

- **[`desktop-backup/`](desktop-backup/README.md)** — Native **Ubuntu** (GTK3 + WebKit2) and **Windows** (WebView2 `.exe` + WPD/MTP) desktop app powered by a read-only Dart backend for USB/MTP Android backups:
  - Auto-detects mounted Android devices (Ubuntu GVFS MTP `/run/user/<uid>/gvfs/mtp:*`, Windows Portable Devices via `mtp_helper.exe`)
  - Strictly read-only scanning (skips hidden `.` folders and `Android/data` / `Android/obb` by default, with a toggle for hidden folders)
  - Separates files into **Images**, **Videos**, **Documents**, **Contacts** (`.vcf`/`.vcard`), **Audio**, and **Other**
  - **Grid / List view** with folder filtering, search, pagination, and bulk/individual selection
  - **Floating draggable PiP viewer** to preview images, stream/seek videos (HTTP Range requests + native Picture-in-Picture), play audio, and view PDFs/text/contact files
  - Safe backup engine: free-space check, temp-file copy + `fsync`, optional SHA-256 re-read verification, never overwrites differing existing files, and writes `manifest.json` (`core` v1 format)
  - Clean shutdown: closing the app window automatically stops the local backend
- **`receiver/`** — Read-only backup verifier CLI, local Web UI, and Nautilus right-click integration (**Scripts → Phone Backup → Verify Backup**) that checks `manifest.json`, file sizes, SHA-256 hashes, missing/corrupt files, and extra files. (Wi-Fi HTTPS receiver planned.)
- **`core/`** — Shared pure-Dart `manifest.json` schema (`version: 1`) and strict validation used across apps.
- **`app/`** — Flutter/Kotlin Android backup app prototype (read-only `SourceReader`, streaming `CopyHash`, SAF/MediaStore spikes).

## Install `Phone Backup (USB)` on Ubuntu

### Option 1: Install via `.deb` / `apt` (no `git clone` required)
Download the `.deb` package from [GitHub Releases](https://github.com/rakshi1701/mobile-backup/releases) and install it with `apt` (automatically installs GTK3, WebKit2, GStreamer video codecs including `gstreamer1.0-libav`, and `zenity`):

```bash
curl -LO https://github.com/rakshi1701/mobile-backup/releases/download/v0.1.0/phonebackup-usb_0.1.0_amd64.deb
sudo apt install ./phonebackup-usb_0.1.0_amd64.deb
```

Open **Phone Backup (USB)** from Ubuntu's Applications menu (press Super and search `Phone Backup (USB)`).

*(Note: Plain `sudo apt install https://github.com/...` does not work on a raw git repository URL — upload the `.deb` built by `desktop-backup/linux/build-deb.sh` to a GitHub Release, or host it in a signed APT repository/PPA for `sudo apt install phonebackup-usb`.)*

### Option 2: Install launcher from local repo (no `sudo`)
After building the binary (see **Build & Test** below):

```bash
./desktop-backup/linux/install.sh
```

## Install `Phone Backup (USB)` on Windows (Standalone `.exe`)
Download **`PhoneBackupUSB-Setup-0.1.0.exe`** from [GitHub Releases](https://github.com/rakshi1701/mobile-backup/releases) and run the installer (no Chrome, no terminal, no `git clone` required).

- Runs in a native **WebView2** desktop window (built-in MP4/H.264 video and PDF viewer)
- Accesses connected Android phones directly via **Windows Portable Devices (WPD / MTP)**
- Uninstall anytime from **Windows Settings → Apps → Installed apps → Phone Backup (USB)**

*(Built automatically for every `v*` tag via [`.github/workflows/release.yml`](.github/workflows/release.yml) — can also be triggered manually from GitHub Actions → **Run workflow**.)*

### Optional: Nautilus right-click verifier (`receiver/`)
```bash
./receiver/linux/install.sh
```

Restart Files (`nautilus -q`) once, then right-click any backup folder containing `manifest.json` → **Scripts → Phone Backup → Verify Backup**.

## Uninstall

- **Ubuntu (`.deb` / `apt`):**
  ```bash
  sudo apt remove phonebackup-usb
  ```
- **Windows (`.exe` installer):**
  Open **Windows Settings → Apps → Installed apps → Phone Backup (USB) → Uninstall**.
- **Local `desktop-backup` launcher script (Ubuntu):**
  ```bash
  ./desktop-backup/linux/install.sh --uninstall
  ```
- **Local `receiver` Nautilus script (Ubuntu):**
  ```bash
  ./receiver/linux/install.sh --uninstall
  ```

## How to Use (`Phone Backup (USB)`)
1. Connect your Android phone to Ubuntu or Windows via USB, unlock it, and grant **File Transfer (MTP)** permission.
2. Open **Phone Backup (USB)** from the Applications menu.
3. Click **Scan Phone**.
4. Browse **Images**, **Videos**, **Documents**, **Contacts**, **Audio**, and **Other** in **Grid** or **List** view; click any item to preview or play it in the floating PiP popup.
5. Choose a destination folder and click **Start Backup**.

> **Contacts note:** Android does not expose the live Contacts database over USB/MTP. Export contacts once from your phone's Contacts app (**Settings → Export to file** as `.vcf`) so they appear under **Contacts**.

## Safety Guarantees
- Source files on the phone are **only ever read** — never modified, renamed, or deleted.
- Existing differing files in the backup destination are **never overwritten** (reported as conflicts).
- Local web apps bind strictly to `127.0.0.1` with a per-session token and `Host` validation.

## Build & Test
```bash
cd desktop-backup
dart pub get
dart analyze
dart test
dart compile exe bin/desktop_backup.dart -o build/desktop-backup
./linux/build-deb.sh 0.1.0
```
*(If using Flutter's bundled Dart SDK on Ubuntu, replace `dart` with `/opt/flutter/bin/dart`.)*

See [`desktop-backup/README.md`](desktop-backup/README.md) for desktop-specific details.
