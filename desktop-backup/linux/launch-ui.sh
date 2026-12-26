#!/usr/bin/env bash
set -euo pipefail

# Installed copy gets this set to the repo's desktop-backup/ directory by install.sh.
DEFAULT_APP_DIR="__DESKTOP_BACKUP_DIR__"
LOG_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/phonebackup-usb.log"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_error() {
    local msg="$1"
    if command -v zenity >/dev/null 2>&1; then
        zenity --error --title="Phone Backup (USB)" --text="$msg" >/dev/null 2>&1 || true
    fi
    printf 'Error: %s\n' "$msg" >&2
    exit 1
}

APP_DIR="${DESKTOP_BACKUP_DIR:-$DEFAULT_APP_DIR}"
COMPILED_BIN="$APP_DIR/build/desktop-backup"
ICON_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/phonebackup-usb.svg"
if [[ ! -f "$ICON_PATH" && -f "$APP_DIR/linux/phonebackup-usb.svg" ]]; then
    ICON_PATH="$APP_DIR/linux/phonebackup-usb.svg"
fi

DESKTOP_APP="$SCRIPT_DIR/desktop_app.py"
if [[ ! -f "$DESKTOP_APP" && -f "$APP_DIR/linux/desktop_app.py" ]]; then
    DESKTOP_APP="$APP_DIR/linux/desktop_app.py"
fi

has_webkit() {
    python3 -c 'import gi; gi.require_version("Gtk", "3.0"); gi.require_version("WebKit2", "4.0")' >/dev/null 2>&1
}

mkdir -p "$(dirname "$LOG_FILE")"

if [[ -x "$COMPILED_BIN" && -f "$DESKTOP_APP" ]] && has_webkit; then
    CMD=(python3 "$DESKTOP_APP" --binary "$COMPILED_BIN" --icon "$ICON_PATH")
elif [[ -x "$COMPILED_BIN" ]]; then
    # Fallback to standalone browser app window if WebKit2GTK is unavailable.
    CMD=("$COMPILED_BIN" ui --open)
else
    DART_BIN=""
    if command -v dart >/dev/null 2>&1; then
        DART_BIN="$(command -v dart)"
    elif [[ -x /opt/flutter/bin/dart ]]; then
        DART_BIN="/opt/flutter/bin/dart"
    else
        show_error "Neither compiled desktop-backup binary nor Dart (/opt/flutter/bin/dart) was found."
    fi

    if [[ -z "$APP_DIR" || "$APP_DIR" == "__DESKTOP_BACKUP_DIR__" || ! -f "$APP_DIR/bin/desktop_backup.dart" ]]; then
        show_error "Could not find desktop-backup/bin/desktop_backup.dart. Re-run desktop-backup/linux/install.sh."
    fi

    CMD=("$DART_BIN" run "$APP_DIR/bin/desktop_backup.dart" ui --open)
fi

if command -v setsid >/dev/null 2>&1; then
    setsid -f "${CMD[@]}" >>"$LOG_FILE" 2>&1 </dev/null
else
    nohup "${CMD[@]}" >>"$LOG_FILE" 2>&1 </dev/null &
    disown 2>/dev/null || true
fi
