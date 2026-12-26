#!/usr/bin/env bash
set -euo pipefail

# Installed copy gets this set to the repo's receiver/ directory by install.sh.
DEFAULT_RECEIVER_DIR="__PHONEBACKUP_RECEIVER_DIR__"
LOG_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/phonebackup-ui.log"

show_error() {
    local msg="$1"
    if command -v zenity >/dev/null 2>&1; then
        zenity --error --title="Phone Backup" --text="$msg" >/dev/null 2>&1 || true
    fi
    printf 'Error: %s\n' "$msg" >&2
    exit 1
}

TARGET_DIR="${1:-}"
EXTRA_ARGS=()
if [[ -n "$TARGET_DIR" ]]; then
    if [[ ! -d "$TARGET_DIR" ]]; then
        show_error "Folder not found:
$TARGET_DIR"
    fi
    EXTRA_ARGS=(--dir "$TARGET_DIR")
fi

RECEIVER_DIR="${PHONEBACKUP_RECEIVER_DIR:-$DEFAULT_RECEIVER_DIR}"
COMPILED_BIN="$RECEIVER_DIR/build/phonebackup-receiver"

if command -v phonebackup-receiver >/dev/null 2>&1; then
    CMD=(phonebackup-receiver ui --open "${EXTRA_ARGS[@]}")
elif [[ -x "$COMPILED_BIN" ]]; then
    CMD=("$COMPILED_BIN" ui --open "${EXTRA_ARGS[@]}")
else
    DART_BIN=""
    if command -v dart >/dev/null 2>&1; then
        DART_BIN="$(command -v dart)"
    elif [[ -x /opt/flutter/bin/dart ]]; then
        DART_BIN="/opt/flutter/bin/dart"
    else
        show_error "Neither phonebackup-receiver nor Dart (/opt/flutter/bin/dart) was found."
    fi

    if [[ -z "$RECEIVER_DIR" || "$RECEIVER_DIR" == "__PHONEBACKUP_RECEIVER_DIR__" || ! -f "$RECEIVER_DIR/bin/phonebackup_receiver.dart" ]]; then
        show_error "Could not find receiver/bin/phonebackup_receiver.dart. Re-run receiver/linux/install.sh."
    fi

    CMD=("$DART_BIN" run "$RECEIVER_DIR/bin/phonebackup_receiver.dart" ui --open "${EXTRA_ARGS[@]}")
fi

mkdir -p "$(dirname "$LOG_FILE")"
nohup "${CMD[@]}" >>"$LOG_FILE" 2>&1 </dev/null &
disown 2>/dev/null || true
