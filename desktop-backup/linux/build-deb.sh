#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PKG_NAME="phonebackup-usb"
VERSION="${1:-0.1.0}"
ARCH="amd64"
BINARY="$APP_DIR/build/desktop-backup"
OUT_DEB="$APP_DIR/build/${PKG_NAME}_${VERSION}_${ARCH}.deb"

if [[ ! -x "$BINARY" ]]; then
    echo "Compiled binary not found: $BINARY" >&2
    echo "Compile first: cd desktop-backup && /opt/flutter/bin/dart compile exe bin/desktop_backup.dart -o build/desktop-backup" >&2
    exit 1
fi

if ! command -v dpkg-deb >/dev/null 2>&1; then
    echo "dpkg-deb is required to build .deb packages." >&2
    exit 1
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p \
    "$STAGE/DEBIAN" \
    "$STAGE/opt/$PKG_NAME" \
    "$STAGE/usr/bin" \
    "$STAGE/usr/share/applications" \
    "$STAGE/usr/share/icons/hicolor/scalable/apps"
chmod 755 "$STAGE" "$STAGE/DEBIAN" "$STAGE/opt" "$STAGE/opt/$PKG_NAME" \
    "$STAGE/usr" "$STAGE/usr/bin" "$STAGE/usr/share" \
    "$STAGE/usr/share/applications" "$STAGE/usr/share/icons" \
    "$STAGE/usr/share/icons/hicolor" "$STAGE/usr/share/icons/hicolor/scalable" \
    "$STAGE/usr/share/icons/hicolor/scalable/apps"

cp "$BINARY" "$STAGE/opt/$PKG_NAME/desktop-backup"
chmod 755 "$STAGE/opt/$PKG_NAME/desktop-backup"

cp "$SCRIPT_DIR/desktop_app.py" "$STAGE/opt/$PKG_NAME/desktop_app.py"
chmod 755 "$STAGE/opt/$PKG_NAME/desktop_app.py"

cp "$SCRIPT_DIR/phonebackup-usb.svg" \
   "$STAGE/usr/share/icons/hicolor/scalable/apps/${PKG_NAME}.svg"
chmod 644 "$STAGE/usr/share/icons/hicolor/scalable/apps/${PKG_NAME}.svg"

cat >"$STAGE/usr/bin/$PKG_NAME" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
exec python3 /opt/phonebackup-usb/desktop_app.py \
    --binary /opt/phonebackup-usb/desktop-backup \
    --icon /usr/share/icons/hicolor/scalable/apps/phonebackup-usb.svg \
    "$@"
EOF
chmod 755 "$STAGE/usr/bin/$PKG_NAME"

cat >"$STAGE/usr/share/applications/${PKG_NAME}.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Phone Backup (USB)
Comment=Scan connected Android phone over USB, separate Images/Videos/Documents/Contacts, and back up safely
Exec=/usr/bin/phonebackup-usb
Icon=phonebackup-usb
Terminal=false
Categories=Utility;FileTools;
StartupNotify=true
StartupWMClass=phonebackup-usb
EOF
chmod 644 "$STAGE/usr/share/applications/${PKG_NAME}.desktop"

cat >"$STAGE/DEBIAN/control" <<EOF
Package: ${PKG_NAME}
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: ${ARCH}
Maintainer: Rakshith <rakshith@local>
Depends: python3, python3-gi, gir1.2-gtk-3.0, gir1.2-webkit2-4.0, gstreamer1.0-plugins-good, gstreamer1.0-plugins-bad, gstreamer1.0-plugins-ugly, gstreamer1.0-libav, zenity, coreutils
Recommends: vlc
Description: Native Ubuntu backup app for USB-connected Android phones
 Scans mounted Android MTP devices strictly read-only, separates files into
 Images, Videos, Documents, Contacts (.vcf/.vcard), Audio, and Other, provides
 a Grid view with a floating PiP preview player, and backs up selected files
 with SHA-256 verification and manifest.json output.
EOF
chmod 644 "$STAGE/DEBIAN/control"

cat >"$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
exit 0
EOF
chmod 755 "$STAGE/DEBIAN/postinst"

mkdir -p "$APP_DIR/build"
dpkg-deb --build --root-owner-group "$STAGE" "$OUT_DEB"
echo "Built package: $OUT_DEB"
