#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RECEIVER_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SOURCE_SCRIPT="$SCRIPT_DIR/nautilus/Verify Backup"
SOURCE_LAUNCHER="$SCRIPT_DIR/launch-ui.sh"
SOURCE_ICON="$SCRIPT_DIR/phonebackup.svg"

MODE="install"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
SCRIPTS_BASE="$DATA_HOME/nautilus/scripts"
APPS_DIR="$DATA_HOME/applications"
ICON_DIR="$DATA_HOME/icons/hicolor/scalable/apps"
APP_SUPPORT_DIR="$DATA_HOME/phonebackup"

usage() {
    cat <<'EOF'
Usage:
  install.sh [--install] [--data-home <path>] [--scripts-dir <path>]
  install.sh --uninstall [--data-home <path>] [--scripts-dir <path>]

Installs (no sudo required):
  - "Phone Backup" app launcher in Ubuntu Applications menu (opens the Web UI)
  - "Phone Backup -> Verify Backup" Nautilus right-click script (opens the Web UI)
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --install)
            MODE="install"
            shift
            ;;
        --uninstall)
            MODE="uninstall"
            shift
            ;;
        --data-home)
            [[ $# -ge 2 ]] || { echo "Missing value for --data-home" >&2; exit 64; }
            DATA_HOME="$2"
            SCRIPTS_BASE="$DATA_HOME/nautilus/scripts"
            APPS_DIR="$DATA_HOME/applications"
            ICON_DIR="$DATA_HOME/icons/hicolor/scalable/apps"
            APP_SUPPORT_DIR="$DATA_HOME/phonebackup"
            shift 2
            ;;
        --scripts-dir)
            [[ $# -ge 2 ]] || { echo "Missing value for --scripts-dir" >&2; exit 64; }
            SCRIPTS_BASE="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 64
            ;;
    esac
done

TARGET_NAUTILUS_DIR="$SCRIPTS_BASE/Phone Backup"
TARGET_NAUTILUS_SCRIPT="$TARGET_NAUTILUS_DIR/Verify Backup"
TARGET_LAUNCHER="$APP_SUPPORT_DIR/launch-ui.sh"
TARGET_DESKTOP="$APPS_DIR/phonebackup.desktop"
TARGET_ICON="$ICON_DIR/phonebackup.svg"

if [[ "$MODE" == "uninstall" ]]; then
    for f in "$TARGET_NAUTILUS_SCRIPT" "$TARGET_LAUNCHER" "$TARGET_DESKTOP" "$TARGET_ICON"; do
        if [[ -f "$f" ]]; then
            rm -f "$f"
            echo "Removed: $f"
        fi
    done
    rmdir "$TARGET_NAUTILUS_DIR" 2>/dev/null || true
    rmdir "$APP_SUPPORT_DIR" 2>/dev/null || true
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS_DIR" 2>/dev/null || true
    exit 0
fi

mkdir -p "$TARGET_NAUTILUS_DIR" "$APP_SUPPORT_DIR" "$APPS_DIR" "$ICON_DIR"

inject_receiver_dir() {
    local src="$1"
    local dst="$2"
    python3 - "$src" "$dst" "$RECEIVER_DIR" <<'PY'
import sys

src, dst, receiver_dir = sys.argv[1], sys.argv[2], sys.argv[3]
escaped = (
    receiver_dir
    .replace("\\", "\\\\")
    .replace('"', '\\"')
    .replace("$", "\\$")
    .replace("`", "\\`")
)
with open(src, "r", encoding="utf-8") as f:
    content = f.read()
placeholder = "__PHONEBACKUP_RECEIVER_DIR__"
if placeholder not in content:
    raise SystemExit(f"Placeholder {placeholder} not found in {src}")
content = content.replace(placeholder, escaped, 1)
with open(dst, "w", encoding="utf-8") as f:
    f.write(content)
PY
    chmod +x "$dst"
}

inject_receiver_dir "$SOURCE_LAUNCHER" "$TARGET_LAUNCHER"
inject_receiver_dir "$SOURCE_SCRIPT" "$TARGET_NAUTILUS_SCRIPT"
cp "$SOURCE_ICON" "$TARGET_ICON"

python3 - "$TARGET_DESKTOP" "$TARGET_LAUNCHER" "$TARGET_ICON" <<'PY'
import sys

desktop_path, launcher_path, icon_path = sys.argv[1], sys.argv[2], sys.argv[3]
# Quote Exec path per Desktop Entry spec when needed.
def quote_exec(p: str) -> str:
    if any(ch in p for ch in ' \t\n"\'\\><~|&;$*?#()`'):
        escaped = p.replace('\\', '\\\\').replace('"', '\\"').replace('$', '\\$').replace('`', '\\`')
        return f'"{escaped}"'
    return p

content = f"""[Desktop Entry]
Type=Application
Name=Phone Backup
Comment=Verify phone backups in a local web interface
Exec={quote_exec(launcher_path)}
Icon={icon_path}
Terminal=false
Categories=Utility;FileTools;
StartupNotify=false
"""
with open(desktop_path, "w", encoding="utf-8") as f:
    f.write(content)
PY

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS_DIR" 2>/dev/null || true

echo "Installed app launcher: $TARGET_DESKTOP"
echo "Installed launcher helper: $TARGET_LAUNCHER"
echo "Installed Nautilus script: $TARGET_NAUTILUS_SCRIPT"
echo "Installed icon: $TARGET_ICON"
echo ""
echo "How to open (no terminal needed):"
echo "  - Press Super (Windows key), search 'Phone Backup', and click it."
echo "  - Or in Files (Nautilus), right-click a backup folder:"
echo "      Scripts -> Phone Backup -> Verify Backup"
