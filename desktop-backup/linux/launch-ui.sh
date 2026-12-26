#!/usr/bin/env bash
set -euo pipefail

# Installed copy gets this set to the repo's desktop-backup/ directory by install.sh.
DEFAULT_APP_DIR="__DESKTOP_BACKUP_DIR__"
LOG_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/phonebackup-usb.log"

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

if [[ -x "$COMPILED_BIN" ]]; then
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

mkdir -p "$(dirname "$LOG_FILE")"
if command -v setsid >/dev/null 2>&1; then
    setsid -f "${CMD[@]}" >>"$LOG_FILE" 2>&1 </dev/null
else
    nohup "${CMD[@]}" >>"$LOG_FILE" 2>&1 </dev/null &
    disown 2>/dev/null || true
fi
