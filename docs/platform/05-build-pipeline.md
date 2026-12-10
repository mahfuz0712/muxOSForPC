# 5. Build pipeline

```
push / PR ──► ci.yml:  lint (bash -n, shellcheck, XML/JSON)  ·  cmake build in debian:trixie  ·  ctest  ·  helper --dry-run
tag / manual ──► build-iso.yml (privileged debian:trixie container):
     scripts/build-debs.sh  → dpkg-buildpackage → out/debs/*.deb
     scripts/build-iso.sh   → lb config/build with .debs in config/packages.chroot → out/*.iso + sha256
     upload-artifact (14 days)
Later: QEMU+OVMF boot test of the ISO (milestone 3) · installer test into a virtual disk (milestone 5)
```
Release assets are limited to 2 GiB per file; larger ISOs need external hosting. GitHub-hosted runners have limited disk;
the workflow must be watched for "no space left" failures.
