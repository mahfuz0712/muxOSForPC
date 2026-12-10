#!/bin/bash
# Build the muxOS .deb packages into ./out/debs (run on Debian 13 trixie).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p out/debs
sudo apt-get update
sudo apt-get install -y --no-install-recommends build-essential devscripts equivs fakeroot
sudo mk-build-deps -i -r -t "apt-get -y --no-install-recommends" debian/control
dpkg-buildpackage -us -uc -b
mv ../*.deb out/debs/
rm -f ../muxos_* ../mux-* ../muxos-*
echo "Packages in out/debs:"; ls -1 out/debs
