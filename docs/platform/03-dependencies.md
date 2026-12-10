# 3. Dependency analysis

| Need | Choice | License | Notes |
|---|---|---|---|
| Base OS | Debian 13 trixie | various (DFSG) | stable, 5 y support |
| Toolkit | Qt 6.8 (Debian) | LGPL + **GPL-3 (WaylandCompositor)** | forces GPL-3 for muxwm; whole repo GPL-3+ |
| Display login | greetd + cage | GPL-3 / MIT | tiny, scriptable |
| Terminal emulation | libvterm | MIT | no scrollback built in (we keep our own) |
| Audio | PipeWire + WirePlumber | MIT | volume via `wpctl` |
| Network | NetworkManager | GPL-2+ | UI for it still to be written |
| Boot | GRUB 2, shim-signed, os-prober, efibootmgr | GPL-3 / BSD | Secure Boot chain is Debian's |
| ISO | live-build, live-boot, live-config | GPL | |
| Installer helpers | parted, dosfstools, e2fsprogs, squashfs-tools, jq | GPL | |
| Media tool | Rufus | GPL-3 | Windows-only; Linux needs a separate implementation |
| Fonts | Roboto (Apache-2), JetBrains Mono (OFL), Orbitron (OFL, optional) | | |
| X11 apps | (none) | | XWayland not in the compositor yet: `xwayland-satellite` is the candidate |

Risks in the list: Qt Wayland Compositor has no XWayland support; GPL-3 is incompatible with proprietary plugin use;
Rufus cannot be built for Linux.
