#!/bin/bash
# Build the muxOS live ISO. Needs root, ~15 GB free disk, network. Expects out/debs/*.deb
# (run scripts/build-debs.sh first). Result: out/muxos-<date>-amd64.iso
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(id -u)" -eq 0 ] || { echo "run as root (sudo)"; exit 1; }
ls out/debs/*.deb >/dev/null 2>&1 || { echo "no .debs in out/debs; run scripts/build-debs.sh"; exit 1; }
command -v lb >/dev/null || apt-get install -y live-build

cp out/debs/*.deb distro/config/packages.chroot/
cd distro
lb clean --purge || true
lb config
lb build
cd ..
mkdir -p out
ISO=$(ls distro/*.iso | head -n1)
OUT="out/muxos-$(date +%Y%m%d)-amd64.iso"
mv "$ISO" "$OUT"
( cd out && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256" )
ls -lh "$OUT"
