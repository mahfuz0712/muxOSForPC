# Building

## Program
```bash
cmake -S . -B build -G Ninja -DMUX_BUILD_TESTS=ON
cmake --build build
QT_QPA_PLATFORM=offscreen ctest --test-dir build --output-on-failure
```
Options: `MUX_BUILD_DESKTOP`, `MUX_BUILD_APPS`, `MUX_BUILD_INSTALLER`, `MUX_BUILD_TESTS`.

## Packages and ISO (Debian 13 host or container)
```bash
scripts/build-debs.sh          # -> out/debs/*.deb
sudo scripts/build-iso.sh      # -> out/muxos-<date>-amd64.iso (+ .sha256)
```
Or run **Actions → Build ISO**. The ISO is uploaded as a workflow artifact (14 days). GitHub release assets are limited
to 2 GiB per file; if the ISO is larger it must be hosted elsewhere.

## Optional font
`scripts/fetch-fonts.sh` downloads Orbitron. Without it the UI uses Roboto.
