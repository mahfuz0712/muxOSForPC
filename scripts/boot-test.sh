#!/bin/bash
# Boot a muxOS ISO headless in QEMU (UEFI/OVMF) and take screenshots at intervals via the QEMU monitor.
# Usage: scripts/boot-test.sh <iso> <outdir> [seconds-between-shots=30] [shots=8]
set -uo pipefail
ISO="$1"; OUT="$2"; STEP="${3:-30}"; N="${4:-8}"
mkdir -p "$OUT"
OVMF=/usr/share/OVMF/OVMF_CODE_4M.fd
[ -f "$OVMF" ] || OVMF=$(ls /usr/share/OVMF/OVMF_CODE*.fd | head -n1)
ACCEL=tcg
[ -w /dev/kvm ] && ACCEL=kvm
echo "accel=$ACCEL ovmf=$OVMF"
qemu-system-x86_64 -machine q35,accel=$ACCEL -m 4096 -smp 2 \
    -drive if=pflash,format=raw,readonly=on,file="$OVMF" \
    -cdrom "$ISO" -boot d -vga virtio -display none \
    -serial file:"$OUT/serial.log" \
    -monitor unix:/tmp/qemu-mon.sock,server,nowait &
QP=$!
sleep 5
for i in $(seq 1 "$N"); do
    sleep "$STEP"
    echo "screendump $OUT/shot-$i.ppm" | socat - UNIX-CONNECT:/tmp/qemu-mon.sock >/dev/null 2>&1 || true
    sleep 1
    [ -f "$OUT/shot-$i.ppm" ] && convert "$OUT/shot-$i.ppm" "$OUT/shot-$i.png" && rm -f "$OUT/shot-$i.ppm"
    kill -0 "$QP" 2>/dev/null || { echo "qemu exited"; break; }
done
kill "$QP" 2>/dev/null
ls -la "$OUT"
