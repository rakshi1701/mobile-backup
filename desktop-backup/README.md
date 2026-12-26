# Phone Backup (USB) — Desktop Workspace

Standalone PC-driven backup web app inside the `backup-system` repository. No Android app install and no terminal required during daily use.

## How it works
1. Connect your Android phone to Ubuntu via USB, unlock it, and grant **File Transfer (MTP)** permission.
2. Open **Phone Backup (USB)** from Ubuntu's Applications menu (press Super, search `Phone Backup (USB)`).
3. Your browser opens the local web UI (`127.0.0.1`, per-session token). The connected phone is detected automatically from `/run/user/<uid>/gvfs/mtp:*`.
4. Click **Scan Phone**. Files are read **strictly read-only** and separated into:
   - **Images**
   - **Videos**
   - **Documents**
   - **Audio**
   - **Other**
5. Toggle whole categories, individual folders, or individual files (Images, Videos, and Documents are pre-selected by default).
6. Choose a backup destination folder, pick the layout (`Keep original phone folders` or `Group into Images / Videos / Documents`), and click **Start Backup**.
7. Selected files are copied to temporary files, flushed (`fsync`), optionally re-read and verified with SHA-256, renamed atomically, and recorded in `manifest.json` using the shared `core` v1 format (compatible with `receiver/` verification). Existing differing files are never overwritten.

## Install / Uninstall Launcher
```bash
./desktop-backup/linux/install.sh
./desktop-backup/linux/install.sh --uninstall
```

## Build & Test
```bash
cd desktop-backup
/opt/flutter/bin/dart pub get --offline
/opt/flutter/bin/dart analyze
/opt/flutter/bin/dart test
/opt/flutter/bin/dart compile exe bin/desktop_backup.dart -o build/desktop-backup
```
