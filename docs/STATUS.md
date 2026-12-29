# Status

Legend: **Written** = code is in the repo. **Built** = compiled successfully. **Tested** = run on a VM/hardware.

| Component | Written | Built | Tested |
|---|---|---|---|
| Mux QML module, HUD widgets | yes | **yes (CI)** | unit tests pass (CI) |
| muxwm compositor + shell | yes | **yes (CI)** | no |
| greetd greeter, PAM login | yes | yes (CI) | **greeter shown on an installed system in QEMU; wrong password shows an error, right password opens the desktop**. Lock screen not exercised yet |
| Files, Terminal, Notepad, Calculator, Settings | yes | **yes (CI)** | no |
| Installer UI + helper | yes | **yes (CI)** | **helper tested in QEMU (UEFI): installs to a blank virtual disk, the installed system boots, `systemctl` reports `running`, login works.** The installer *UI* itself has not been clicked through |
| Debian packaging | yes | yes (CI) | installed in the live ISO, which booted in QEMU |
| live-build ISO definition | yes | **yes (CI, ~1.2 GiB)** | **boots in QEMU/UEFI** |
| GitHub Actions workflows | yes | CI green on main; Build ISO: see below | - |
| Quick Settings panel (UI + D-Bus backend) | yes | **yes (CI)** | **partly: in QEMU the panel opens, Escape and outside-click close it, Wi-Fi/Bluetooth/brightness show Unavailable (no such devices), volume shows; real hardware untested** |
| Installer: alongside Windows (shrink NTFS, shared ESP, os-prober) | yes | yes (CI) | see "Alongside-Windows test" below |
| Settings: Network, Bluetooth, Display, Sound, Power modes, Devices & Drivers, Software, Account/XMR ID | yes | **yes (CI, QML smoke test)** | see "Settings test" below; real Wi-Fi/Bluetooth/drivers untested |
| Mouse & Touchpad settings | yes (stored) | yes | **not applied by the compositor yet** |
| Boot manager, Recovery Environment | **planned only** ([platform/](platform/)) | - | - |
| Media Creation Tool | separate repo `muxMediaCreationTool` (Phase 2; USB writing still disabled there) | - | - |

Known limitations: no XWayland (X11-only apps will not start); KMS (`eglfs`) session needs video/render/input group
access and is the biggest hardware risk; installer erases a whole disk only (UEFI only); Secure Boot is not supported
or claimed.

QEMU boot test (CI job `boot-test`, UEFI/OVMF, software rendering, run 48780821349 on 488a5c7): the live ISO builds and boots,
auto-logs in as `muxos`, muxwm starts on KMS, desktop/panel/dock/launcher icons render, Quick Settings opens and closes,
Files opens from the dock. Greeter/lock screen, installer-to-disk and a second boot of an installed system are **not yet tested**.
Install test (workflow `install-test`, `scripts/install-test.py`, run 48939678557 on 5bc876a, helper from the repo run against the
48930160531 ISO): the helper partitions a blank 16 GB virtual disk (GPT, ESP + ext4), copies the system, creates the user, installs
GRUB, and the installed disk boots to the muxOS greeter. Bugs found and fixed this way: missing `/dev/pts` in the chroot, `live-tools`
diverting `update-initramfs`, and the live auto-login greetd config being kept on the installed system.
Alongside-Windows test (`install-test` mode `alongside`, run 49010444595 on f60079b, in QEMU): a fake Windows disk (GPT, ESP,
NTFS C: with files, recovery partition) is shrunk with ntfsresize, muxOS root is created in the freed space, the existing ESP is
reused. Verified afterwards: Windows files still match their sha256, the ESP's `bootmgfw.efi` is unchanged, the `MUXOS` NVRAM entry
exists, the GRUB menu has muxOS and "Windows Boot Manager" entries, and the installed system boots to the greeter and a password
login opens a session. Bugs found this way: parted's shrink confirmation prompt, os-prober missing a Windows whose ESP is mounted
(the helper now adds an explicit chainload entry). **The fake Windows is not a real Windows 11**: the Windows Boot Manager entry
has not been booted, and real NTFS volumes/BitLocker/Fast Startup states are untested.
Settings test (boot-test, run 49008885995): all pages open in the live session without errors and show real data (Ethernet from
NetworkManager, PCI/USB devices, PipeWire output). Wi-Fi, Bluetooth, brightness, driver installs and apt installs from the pages
have **not** been exercised (the VM has no such hardware / the test does not click them). Known layout issue: the Settings window
extends below the dock on a 1024x640 screen.
USB-stick boot (boot-test with `usb=1`, run 49072782863): the ISO attached to QEMU as a raw USB mass-storage disk (what a written
pendrive looks like) boots UEFI, auto-logs in and shows the desktop. A real pendrive on real firmware is untested.
Not tested: installing from the graphical installer UI (only the helper is driven), NVMe/real disks, Secure Boot.
The ISO on `main` must be rebuilt to carry the final helper (the install test shipped it on a virtual USB stick).
Real hardware is untested.

Quick Settings: "Dark Mode" and "Do Not Disturb" store a preference only (no light theme / notification daemon exist yet);
Auto-Rotate only shows on devices with an accelerometer and is not functional. See [HARDWARE.md](HARDWARE.md).

## Round 3 (after the first VirtualBox test, ISO run 49143498314)

Checked in QEMU (CI): boot menu (Live Mode / Graphical Install / Advanced Options, UEFI and BIOS menus written into the ISO),
window zones (maximize, left/right tile keep the position between top bar and dock), Display/Appearance pages, Files and Settings
open, installed system (erase mode) still boots to the greeter with the software-rendered cage greeter and logs in.
**Not verified**: the VirtualBox graphics crash fix itself (cause: cage/wlroots dmabuf import; the greeter now uses pixman +
Qt software rendering), audio output on real sound cards (ALSA mixers are unmuted at login, firmware packages added), the
first-boot `apt-get update` service, zram/earlyoom effect on speed, resolution/refresh/scale changes (written to a KMS config at
sign-in, not yet observed), the "Graphical Install" entry opening the installer, mouse-drag resize and snap layouts (keyboard
snapping verified, mouse not).
Known open: touchpad gestures and Mouse & Touchpad settings are not applied; no colour calibration; the live ISO still carries a
`console=ttyS0` boot parameter used by the tests; zApps Store is the apt front end until its catalogue is defined.

## Round 4: Wayfire + mux-shell is the default session (ISO run 49352239254, boot-test 151883796951)

Checked in QEMU (CI, software rendering): the live session starts `wayfire` with `mux-shell` (layer-shell background, top panel,
dock, desktop icons, Quick Settings/Launcher overlays). Settings pages and Files open as Wayland clients; Wayfire draws the window
decorations; Super+Up/Left/Right tile; Firefox opens and typing in its address bar works (`hello123`); an X11 app (xterm) runs
through XWayland (needed by tools such as airgeddon). The legacy Qt compositor `muxwm` remains as fallback
(`[session] compositor=muxwm` in `~/.config/mux/mux.conf`).
**Not verified**: touchpad tap/gestures and numpad (need real hardware), task tabs for running windows (the panel list is empty
until `wlr-foreign-toplevel` is wired), swaylock lock screen and idle lock, Wi-Fi list in Quick Settings, window maximize vs
panel/dock work area under Wayfire (Firefox maximized over the panel), duplicate title bar on MUX apps (client frame + Wayfire
decoration), VirtualBox, real hardware, installed-system boot with the Wayfire session.

## Round 5: developer workflow, task tabs, lock (ISO run 49979448017, earlier ISO run 49971493651)

Checked in QEMU (CI, boot-test with network): in the live session `sudo apt-get install gcc g++ cmake ninja-build wget` works,
`g++` compiles and runs a C++ program, `wget` downloads the VS Code `.deb` (263 MB) from code.visualstudio.com,
`apt-get install ./code.deb` installs it and `code` opens a window on Wayland (run 49971493651; in run 49979448017 its window
stayed blank during the screenshot window, so first-start speed under software rendering is unconfirmed).
Task tabs (Wayfire IPC) show the running Firefox icon. (Superseded by Round 6: the lock screen is now swaylock, see below.)

## Round 6/7: lock, idle, input, audio, Wi-Fi, overlay input (ISO runs 50040619146, 50047216641, 51299776342; boot-test 51306307469)

**Tested in QEMU (CI)**
- Lock: swaylock + Wayfire `session-lock` plugin. Super+L locks (black, accent ring), wrong password shows "Wrong", `live` unlocks;
  idle lock via swayidle (test timeout 20 s) locks and unlocks. Default idle timeout comes from `[lockscreen] timeout_minutes` (10).
- Installed system (install-test, erase mode, run 50042726698): boots, greeter, wrong password rejected, right password starts
  `wayfire`, `swayidle`, `mux-shell`. Alongside-Windows mode was not re-run with the final ISO.
- Audio: PipeWire sink "Built-in Audio Analog Stereo" on the emulated HDA card; `speaker-test` ran. Real sound output not heard.
- Numpad: kp_1..3 in an XWayland xterm gives `123`. `mux-wayfire-conf` writes tap_to_click/natural_scroll/cursor_speed/numlock.
- Wi-Fi: with mac80211_hwsim + hostapd, `nmcli` lists "MUX-Test"; Quick Settings "Wi-Fi networks" row expands and shows MUX-Test.
  Connecting through the UI (password entry) not tested.
- Quick Settings: click outside closes; Meta+Space opens the launcher and Esc closes it. Esc inside Quick Settings did NOT close the
  panel in the last run; fixed by a `Shortcut` (commit "Quick Settings: Escape via Shortcut..."), **not yet re-tested**.
- MUX terminal: runs `/tmp/h` compiled with g++ ("hello from g++"); apt install works from it.

**Built, never exercised**: Bluetooth list/connect in Quick Settings (no adapter in QEMU), desktop right-click menu, Night Light overlay,
Super+T / Super+D bindings, live reload of wayfire.ini.

**Needs the real laptop**: touchpad tap and 3-finger gestures, Bluetooth, real Wi-Fi connect, real audio, speed, USB boot,
Windows dual boot, VirtualBox greeter. Not final until those pass.

## Round 8: real-laptop feedback (TECNO laptop, ISO written with Rufus)

Source of truth for this round: the user booted a previous ISO on real hardware and reported ~21 problems. Everything below says what
exists in the repo, what CI compiled, what ran in QEMU, and what is **not** verified. Nothing in this round has been tested on real hardware by me.

| Problem reported | What was done | Verified |
|---|---|---|
| Debian splash at boot | muxOS splash bitmaps replace Debian's in the ISO tree; a CI gate fails the build if "Debian GNU/Linux" is in the boot menu text | CI gate passes (text only); the splash image itself was not looked at on a screen |
| Natural scroll / tap-to-click not saved, Wi-Fi and Bluetooth switches in Settings did nothing | **Root cause found:** `HudSwitch.toggled()` already carries the new value, the handlers used `!checked` and wrote the opposite state. Fixed in Input, Wi-Fi, Bluetooth pages; the live apply now also goes through Wayfire IPC | compiled (CI); **behaviour not tested in a session; the Wayfire IPC method name is unconfirmed (failures are ignored)** |
| Bluetooth off / not visible | rfkill unblock, power on, discoverable, scan through BlueZ D-Bus while the list is open, `bt-agent`, `main.conf`, `libspa-0.2-bluetooth` | **not testable in QEMU; needs real hardware** |
| No speaker/mic sound | `mux-audio-init` unmutes ALSA/WirePlumber at login, `pipewire-alsa`, `sof` firmware kept, `mux-diag` writes `~/mux-diagnostics.txt` | **cannot be tested in QEMU; root cause unknown until the user sends diagnostics** |
| Quick Settings: Wi-Fi/Bluetooth chevrons, no Night Light, no About | done | compiled + QML smoke (CI); visual check in the new boot-test screenshots |
| Windows-style open animation, no jelly | `wobbly` removed, fade open/close 150 ms | not seen on screen |
| Super opens the launcher; GNOME-style fullscreen launcher | `<super>` binding + fullscreen grid with search | modifier-only binding **untested** |
| Dock: minimized/running apps, pin/unpin; CPU/RAM graph in the panel | done; Settings > Dock page | compiled; runtime not yet seen |
| Camera app | Qt Multimedia app `mux-camera` | compiled; no camera in QEMU so only the "No camera" state can be seen |
| GTK windows white | `mux-gtk-theme` writes dark gtk-3/4 CSS at login; VS Code/Chromium Wayland flags; portals default to gtk | **not verified** |
| Settings: Display dropdown overlap, Wi-Fi/Ethernet entries, Battery, no Night Light/auto-rotate | done | compiled + QML smoke |
| Multiple monitors | **not done** (needs `wlr-randr` UI + persistence) | - |
| Slow, hot, battery drain | VM-aware renderer, battery tuning service, RAM tuning (earlier round), thermald | **no real-hardware measurement** |
| VirtualBox: only a cursor | software cursor + software rendering when `systemd-detect-virt` reports a VM | **not tested in VirtualBox** |
| ISO only 1.2 GB | developer toolchain (gcc, cmake, clang, jdk, node, go, rust, python, docker.io ...), LibreOffice, VLC, GIMP ... in the package list: ~3.1 GiB ISO | size measured in CI |
| Remove Firefox, preinstall nexus Browser | nexusBrowser is a Chromium source build that has no release and its last CI run died with "no space left on device" on a free runner. The ISO build now installs the latest nexusbrowser release `.deb` and drops Firefox **if one exists**; today Firefox stays | no .deb exists |
| SetupCompiler | completed (see its repo, branch `feature/complete-mmr-tools`): `mmr` CLI, wizard, installed-apps tab, verified .mmr v2, legacy read; preinstalled in the ISO | 12 tests + real .deb install in CI; the GUI was only constructed offscreen |
