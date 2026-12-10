# 2. Repository structure

| Repo | Contents | Now |
|---|---|---|
| `muxOSForPC` (this) | desktop, apps, installer, packaging, ISO definition, docs | exists |
| `mux-boot-manager` | GRUB theme, generators (`/etc/grub.d` scripts), ESP management helpers, VM boot tests | create at milestone 2 |
| `mux-recovery` | recovery initramfs/rootfs builder, recovery GUI | create at milestone 4 |
| `mux-media-creation-tool` | Rufus fork + Linux implementation | create at milestone 7 |

Android muxOS and the ARM port are separate future repositories. Until a split is needed, new code starts as a
directory in `muxOSForPC` (`boot/`, `recovery/`) to avoid premature repo sprawl; it moves out when it has its own release cycle.
(Not to be confused with the unrelated *MUX Recovery* project for the Lenovo TB-X505X tablet.)
