# Status

Legend: **Written** = code is in the repo. **Built** = compiled successfully. **Tested** = run on a VM/hardware.

| Component | Written | Built | Tested |
|---|---|---|---|
| Mux QML module, HUD widgets | yes | **yes (CI)** | unit tests pass (CI) |
| muxwm compositor + shell | yes | **yes (CI)** | no |
| greetd greeter, lock screen, PAM | yes | no | greeter not exercised yet (live ISO auto-logs in) |
| Files, Terminal, Notepad, Calculator, Settings | yes | **yes (CI)** | no |
| Installer UI + helper | yes | **yes (CI)** | helper dry-run only (`--dry-run`, plus argument-safety checks) |
| Debian packaging | yes | yes (CI) | installed in the live ISO, which booted in QEMU |
| live-build ISO definition | yes | **yes (CI, ~1.2 GiB)** | **boots in QEMU/UEFI** |
| GitHub Actions workflows | yes | CI green on main; Build ISO: see below | - |
| Quick Settings panel (UI + D-Bus backend) | yes | **yes (CI)** | **partly: in QEMU the panel opens, Escape and outside-click close it, Wi-Fi/Bluetooth/brightness show Unavailable (no such devices), volume shows; real hardware untested** |
| Boot manager, Recovery Environment, Media Creation Tool | **planned only** ([platform/](platform/)) | - | - |

Known limitations: no XWayland (X11-only apps will not start); KMS (`eglfs`) session needs video/render/input group
access and is the biggest hardware risk; installer erases a whole disk only (UEFI only); Secure Boot is not supported
or claimed.

QEMU boot test (CI job `boot-test`, UEFI/OVMF, software rendering, run 48780821349 on 488a5c7): the live ISO builds and boots,
auto-logs in as `muxos`, muxwm starts on KMS, desktop/panel/dock/launcher icons render, Quick Settings opens and closes,
Files opens from the dock. Greeter/lock screen, installer-to-disk and a second boot of an installed system are **not yet tested**.
Real hardware is untested.

Quick Settings: "Dark Mode" and "Do Not Disturb" store a preference only (no light theme / notification daemon exist yet);
Auto-Rotate only shows on devices with an accelerometer and is not functional. See [HARDWARE.md](HARDWARE.md).
