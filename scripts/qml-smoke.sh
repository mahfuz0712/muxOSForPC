#!/bin/bash
# Start every MUX program headless (offscreen) for a few seconds and fail on QML load errors.
# Usage: scripts/qml-smoke.sh [build-dir]
set -u
cd "$(dirname "$0")/.." || exit 1
B="${1:-build}"
export QT_QPA_PLATFORM=offscreen XDG_RUNTIME_DIR=/tmp/mux-smoke-run MUX_NESTED=1
mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
rc=0
for exe in desktop/compositor/muxwm desktop/greeter/mux-greeter apps/files/mux-files apps/terminal/mux-terminal \
           apps/notepad/mux-notepad apps/calculator/mux-calculator apps/settings/mux-settings apps/camera/mux-camera installer/mux-installer; do
    out=$(timeout 6 "$B/$exe" 2>&1); code=$?
    if [ "$code" -ne 124 ] || echo "$out" | grep -qiE "failed to load|is not a type|TypeError|ReferenceError|Cannot assign|Unable to assign|module .* is not installed|Type .* unavailable|cannot be created"; then
        echo "FAIL $exe (exit $code)"; echo "$out" | head -15; rc=1
    else
        echo "ok   $exe"
        echo "$out" | grep -iE "warning|error" | head -5
    fi
done
exit $rc
