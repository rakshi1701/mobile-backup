#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SOURCE_LAUNCHER="$SCRIPT_DIR/launch-ui.sh"
SOURCE_DESKTOP_APP="$SCRIPT_DIR/desktop_app.py"
SOURCE_ICON="$SCRIPT_DIR/phonebackup-usb.svg"

MODE="install"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

usage() {
    cat <<'EOF'
Usage:
  install.sh [--install] [--data-home <path>]
  install.sh --uninstall [--data-home <path>]

Installs the native "Phone Backup (USB)" Ubuntu app launcher into the
Applications menu (GTK3 + WebKit2 window, no Chrome/terminal/sudo required).
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --install) MODE="install"; shift ;;
        --uninstall) MODE="uninstall"; shift ;;
        --data-home)
            [[ $# -ge 2 ]] || { echo "Missing value for --data-home" >&2; exit 64; }
            DATA_HOME="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 64 ;;
    esac
done

APPS_DIR="$DATA_HOME/applications"
ICON_DIR="$DATA_HOME/icons/hicolor/scalable/apps"
SUPPORT_DIR="$DATA_HOME/phonebackup-usb"

TARGET_LAUNCHER="$SUPPORT_DIR/launch-ui.sh"
TARGET_DESKTOP_APP="$SUPPORT_DIR/desktop_app.py"
TARGET_DESKTOP="$APPS_DIR/phonebackup-usb.desktop"
TARGET_ICON="$ICON_DIR/phonebackup-usb.svg"

if [[ "$MODE" == "uninstall" ]]; then
    for f in "$TARGET_LAUNCHER" "$TARGET_DESKTOP_APP" "$TARGET_DESKTOP" "$TARGET_ICON"; do
        if [[ -f "$f" ]]; then
            rm -f "$f"
            echo "Removed: $f"
        fi
    done
    rmdir "$SUPPORT_DIR" 2>/dev/null || true
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS_DIR" 2>/dev/null || true
    exit 0
fi

mkdir -p "$APPS_DIR" "$ICON_DIR" "$SUPPORT_DIR"

python3 - "$SOURCE_LAUNCHER" "$TARGET_LAUNCHER" "$APP_DIR" <<'PY'
import sys

src, dst, app_dir = sys.argv[1], sys.argv[2], sys.argv[3]
escaped = (
    app_dir
    .replace("\\", "\\\\")
    .replace('"', '\\"')
    .replace("$", "\\$")
    .replace("`", "\\`")
)
with open(src, "r", encoding="utf-8") as f:
    content = f.read()
placeholder = "__DESKTOP_BACKUP_DIR__"
if placeholder not in content:
    raise SystemExit(f"Placeholder {placeholder} not found in {src}")
with open(dst, "w", encoding="utf-8") as f:
    f.write(content.replace(placeholder, escaped, 1))
PY
chmod +x "$TARGET_LAUNCHER"
cp "$SOURCE_DESKTOP_APP" "$TARGET_DESKTOP_APP"
chmod +x "$TARGET_DESKTOP_APP"
cp "$SOURCE_ICON" "$TARGET_ICON"

python3 - "$TARGET_DESKTOP" "$TARGET_LAUNCHER" "$TARGET_ICON" <<'PY'
import sys

desktop_path, launcher_path, icon_path = sys.argv[1], sys.argv[2], sys.argv[3]
def quote_exec(p: str) -> str:
    if any(ch in p for ch in ' \t\n"\'\\><~|&;$*?#()`'):
        escaped = p.replace('\\', '\\\\').replace('"', '\\"').replace('$', '\\$').replace('`', '\\`')
        return f'"{escaped}"'
    return p

content = f"""[Desktop Entry]
Type=Application
Name=Phone Backup (USB)
Comment=Scan connected Android phone over USB, separate Images/Videos/Documents/Contacts, and back up safely
Exec={quote_exec(launcher_path)}
Icon={icon_path}
Terminal=false
Categories=Utility;FileTools;
StartupNotify=true
StartupWMClass=phonebackup-usb
"""
with open(desktop_path, "w", encoding="utf-8") as f:
    f.write(content)
PY

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS_DIR" 2>/dev/null || true

echo "Installed app launcher: $TARGET_DESKTOP"
echo "Installed native wrapper: $TARGET_DESKTOP_APP"
echo "Installed launcher helper: $TARGET_LAUNCHER"
echo "Installed icon: $TARGET_ICON"
echo ""
echo "Open from Ubuntu's Applications menu: press Super and search 'Phone Backup (USB)'."
