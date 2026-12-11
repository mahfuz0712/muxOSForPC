# Status

Legend: **Written** = code is in the repo. **Built** = compiled successfully. **Tested** = run on a VM/hardware.

| Component | Written | Built | Tested |
|---|---|---|---|
| Mux QML module, HUD widgets | yes | **yes (CI)** | unit tests pass (CI) |
| muxwm compositor + shell | yes | **yes (CI)** | no |
| greetd greeter, lock screen, PAM | yes | no | no |
| Files, Terminal, Notepad, Calculator, Settings | yes | **yes (CI)** | no |
| Installer UI + helper | yes | **yes (CI)** | helper dry-run only (`--dry-run`, plus argument-safety checks) |
| Debian packaging | yes | no | no |
| live-build ISO definition | yes | no | no |
| GitHub Actions workflows | yes | CI green on main; Build ISO: see below | - |
| Quick Settings panel (UI + D-Bus backend) | yes | **yes (CI)** | **partly: in QEMU the panel opens, Escape and outside-click close it, Wi-Fi/Bluetooth/brightness show Unavailable (no such devices), volume shows; real hardware untested** |
| Boot manager, Recovery Environment, Media Creation Tool | **planned only** ([platform/](platform/)) | - | - |

Known limitations: no XWayland (X11-only apps will not start); KMS (`eglfs`) session needs video/render/input group
access and is the biggest hardware risk; installer erases a whole disk only (UEFI only); Secure Boot is not supported
or claimed.

Build ISO has failed twice on package names that do not exist in trixie (`policykit-1`, `libqt6waylandeglclienthwintegration6`);
both are fixed, re-run in progress. Nothing has been booted.

Quick Settings: "Dark Mode" and "Do Not Disturb" store a preference only (no light theme / notification daemon exist yet);
Auto-Rotate only shows on devices with an accelerometer and is not functional. See [HARDWARE.md](HARDWARE.md).
