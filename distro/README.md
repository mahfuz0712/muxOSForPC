# distro/ — live ISO definition (Debian live-build)

* `auto/` — `lb config|build|clean` wrappers. This is where the Debian release, ISO name and boot parameters live.
* `config/package-lists/` — Debian packages in the image. Edit these to add or remove software.
* `config/packages.chroot/` — our own `.deb`s (copied in by `scripts/build-iso.sh`; not committed).
* `config/includes.chroot/` — files copied verbatim into the image (greetd config, polkit rule, apt pins).
* `config/hooks/normal/` — scripts run inside the image while it is built.
* `branding/` — os-release, issue, GRUB name (installed by the `muxos-branding` package).

Build: `scripts/build-iso.sh` (needs root and a Debian/Ubuntu host with `live-build`), or run the
**Build ISO** GitHub Actions workflow.
