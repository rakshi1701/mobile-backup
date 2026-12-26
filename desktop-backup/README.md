# Phone Backup (USB) — Desktop Workspace

Native Ubuntu desktop app (GTK3 + WebKit2 window powered by a read-only Dart backend) for USB/MTP Android backups. No Android app install and no terminal required during daily use.

## How it works
1. Connect your Android phone to Ubuntu via USB, unlock it, and grant **File Transfer (MTP)** permission.
2. Open **Phone Backup (USB)** from Ubuntu's Applications menu (press Super, search `Phone Backup (USB)`).
3. The app opens in its **own native Ubuntu window** (no Chrome required) and detects your connected phone from `/run/user/<uid>/gvfs/mtp:*`.
4. Click **Scan Phone**. Files are read **strictly read-only** and separated into **Images**, **Videos**, **Documents**, **Contacts** (`.vcf`/`.vcard`), **Audio**, and **Other**.
5. Browse in **Grid** or **List** view, click any item to preview/play it in the floating PiP popup, and select what to back up.
6. Choose a destination folder and click **Start Backup**. Files are copied safely to temp files, flushed (`fsync`), optionally re-read and verified with SHA-256, never overwrite differing files, and recorded in `manifest.json` (`core` v1 format).
7. Closing the window cleanly shuts down the backend process.

> **Note:** Android does not expose the live Contacts database over USB/MTP. Export contacts once from the phone's Contacts app as `.vcf` so they show up under **Contacts**.

## Install Without Cloning the Git Repo (`.deb` / `apt`)

Build the `.deb` package and upload it to a **GitHub Release**:
```bash
./desktop-backup/linux/build-deb.sh 0.1.0
# Produces: desktop-backup/build/phonebackup-usb_0.1.0_amd64.deb
```

Users can then install it directly with `apt` (automatically installs GTK3, WebKit2, and `zenity` dependencies) — no `git clone` needed:
```bash
curl -LO https://github.com/<user>/<repo>/releases/download/v0.1.0/phonebackup-usb_0.1.0_amd64.deb
sudo apt install ./phonebackup-usb_0.1.0_amd64.deb
```

To uninstall:
```bash
sudo apt remove phonebackup-usb
```

*(If you want plain `sudo apt install phonebackup-usb` without downloading the `.deb` manually, host the `.deb` in a signed APT repository on GitHub Pages or a Launchpad PPA. GitHub itself cannot serve a raw git repo URL to `apt install` directly.)*

## Local Dev Launcher (No `sudo`)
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
./linux/build-deb.sh 0.1.0
```
