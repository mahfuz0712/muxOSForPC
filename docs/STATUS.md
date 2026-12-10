# Status

Legend: **Written** = code is in the repo. **Built** = compiled successfully. **Tested** = run on a VM/hardware.

| Component | Written | Built | Tested |
|---|---|---|---|
| Mux QML module, HUD widgets | yes | no | no |
| muxwm compositor + shell | yes | no | no |
| greetd greeter, lock screen, PAM | yes | no | no |
| Files, Terminal, Notepad, Calculator, Settings | yes | no | no |
| Installer UI + helper | yes | no | helper dry-run only (`--dry-run`, plus argument-safety checks) |
| Debian packaging | yes | no | no |
| live-build ISO definition | yes | no | no |
| GitHub Actions workflows | yes | not run yet | no |
| Boot manager, Recovery Environment, Media Creation Tool | **planned only** ([platform/](platform/)) | - | - |

Known limitations: no XWayland (X11-only apps will not start); KMS (`eglfs`) session needs video/render/input group
access and is the biggest hardware risk; installer erases a whole disk only (UEFI only); Secure Boot is not supported
or claimed.

The first CI run is the first real compile. Expect fix iterations.
