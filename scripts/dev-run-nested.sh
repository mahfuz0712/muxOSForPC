#!/bin/bash
# Run the muxOS shell in a window on top of your current desktop (no install needed).
# Usage: scripts/dev-run-nested.sh [build-dir]
set -euo pipefail
cd "$(dirname "$0")/.."
B="${1:-build}"
[ -x "$B/desktop/compositor/muxwm" ] || { echo "build first: cmake -S . -B $B -G Ninja && cmake --build $B"; exit 1; }
export MUX_NESTED=1
export MUX_DATA_DIR="$PWD/desktop/session/dev-data"
export PATH="$PWD/$B/desktop/compositor:$PWD/$B/apps/files:$PWD/$B/apps/terminal:$PWD/$B/apps/notepad:$PWD/$B/apps/calculator:$PWD/$B/apps/settings:$PWD/$B/installer:$PATH"
[ -n "${WAYLAND_DISPLAY:-}" ] && export QT_QPA_PLATFORM=wayland || export QT_QPA_PLATFORM=xcb
exec muxwm "$@"
