# 1. Technical architecture

```
 Firmware (UEFI)
   └─ MUX Boot Manager (GRUB 2 based, themed)   → muxOS | Windows | other OSes (os-prober) | Recovery | UEFI settings
        ├─ muxOS (Debian 13 kernel + systemd + greetd + muxwm)
        ├─ MUX Recovery Environment (own kernel, initramfs, minimal userspace, recovery GUI)   [planned]
        └─ Live USB (GRUB + live-boot: read-only squashfs + overlay/persistence)
 Installer (live session): MUX Graphical Installer → partitions, copies squashfs, installs GRUB, creates recovery
 Media Creation Tool (Windows/Linux): downloads ISO, verifies, writes USB + persistence layout            [planned]
```

## Components and status
| Component | Approach | Status |
|---|---|---|
| Desktop (`muxwm`, shell, greeter, lock screen, apps) | Qt 6 / QML, Qt Wayland Compositor | written, unbuilt |
| Boot Manager | Themed upstream **GRUB 2** + `os-prober` + generated entries. Not a hard fork until a feature needs it, so Debian's signed-shim chain stays reusable. Mockups: OS list, info side panel, status bar (UEFI/Secure Boot, memory, storage, countdown) | planned (theme first) |
| Recovery Environment | Separate small partition with its own kernel+initramfs and a minimal Debian userspace booting into a Qt recovery GUI (Continue, Startup Repair, System Restore, Backup & Restore, Disk Management, FS repair, Command Prompt, Network, Account recovery, Reinstall) | planned |
| Live USB | `live-build` ISO-hybrid; menu: Live USB / Graphical Install / Advanced; persistence via a second partition labeled `persistence` | ISO definition written; persistence not yet |
| Installer | QML UI + root helper | erase-disk only, written |
| Media Creation Tool | Rufus-derived (GPL-3) on Windows, a compatible cross-platform Qt tool for Linux | planned |

## Rules the design follows
* Windows is never modified except through GRUB discovering it: muxOS gets its **own ESP**; the Windows ESP is not written;
  WinRE/OEM recovery partitions are never touched; boot entry name is exactly `MUXOS`; a removable-path fallback is installed.
* Secure Boot is **not** claimed. It becomes a goal only after signed shim/GRUB/kernel boot has been tested on real machines.
* Every destructive operation requires an explicit user confirmation and has a `--dry-run` path that is exercised in CI.
* Nothing is described as done until it has been built **and** run in a VM (QEMU/OVMF) with a reproducible test.
