# Settings app

`mux-settings` pages and what is behind each one. Anything that cannot work on a given machine shows an **unavailable** state;
nothing is faked.

| Page | Backend | Notes |
|---|---|---|
| Appearance | `[appearance]` in `mux.conf` (live), wallpapers in `/usr/share/mux/wallpapers` | wallpaper, **accent colour** (presets or any hex), **glow** 0-100 (0 = off, cheaper to draw), **transparency** 40-100. muxOS is dark only: there is no light mode or dark-mode switch |
| Display | logind `SetBrightness` / sysfs backlight, Night Light overlay, `[display]` in `mux.conf` | brightness only on machines with a backlight. **Resolution, refresh rate, scale** are read from sysfs / stored and applied by `mux-session` at the next sign-in (KMS config for the compositor, `QT_SCALE_FACTOR` for apps). Colour calibration / ICC profiles: not available |
| Network | `nmcli` (NetworkManager) | Wi-Fi on/off, scan, connect (saved or with password), Ethernet connect/disconnect, IPv4 automatic or manual |
| Bluetooth | `bluetoothctl` (BlueZ) | power, scan, pair (no-PIN devices), connect, forget. **Nearby Share is unavailable**: Debian has no such service |
| Sound | PipeWire `wpctl` | output volume/mute, output and input device, microphone volume/mute. No equalizer yet |
| Mouse & Touchpad | `[input]` in `mux.conf` | **stored only**, not applied: Qt's compositor has no libinput configuration, applying it is open work |
| Power & Lock | power-profiles-daemon (D-Bus), UPower | performance / balanced / power saving; a mode the hardware does not offer is reported |
| Devices & Drivers | `lspci -nnk`, `lsusb`, `mux-system-helper driver-install`, `fwupd` | shows the kernel driver per network/graphics/audio device; installs Debian firmware/driver packages from a fixed whitelist |
| zApps Store (Software) | `apt-cache`, `mux-system-helper apt-*` / `deb-install` | search, install, remove, update, upgrade, install a `.deb` file (through apt, so dependencies resolve) |
| Account | XMR ID (`GET <server>/api/me`) | see below |

## Root helper

`/usr/bin/mux-system-helper` (polkit action `org.muxos.system-helper`, `auth_admin_keep`) runs fixed actions only: `apt-update`,
`apt-upgrade`, `apt-install`, `apt-remove`, `deb-install`, `driver-install`, `firmware-update`, `enable-nonfree-firmware`.
Package names are validated; driver packages must be in the helper's whitelist. It never executes a caller-supplied command line.

## XMR ID

XMR ID is the XMR Lab account (Google sign-in; the API is in the `xmrLabLandingPage` repo). The server address is **not hard-coded**:
set it in the Account page (`[xmrid] server` in `mux.conf`). Signing in from the desktop needs a session token from the
website; a direct desktop sign-in (loopback redirect or device code) needs a change in that backend and does not exist yet.
The token is stored in `~/.config/mux/xmrid-token` with mode 0600.

## Windows (compositor)

Windows live between the top bar and the dock. Drag the title bar to move; drag any edge or corner to resize; double-click the
title bar or press `Super+Up` to maximize; `Super+Left` / `Super+Right` tile to half the screen; `Super+Down` restores.
Dragging a window to the left/right screen edge, a corner or the top edge shows a preview and snaps it there. Hovering the
maximize button opens **snap layouts** (halves, 2/3 + 1/3, three columns, four quarters).

## Not possible yet (and why)

* Touchpad gestures and applying Mouse & Touchpad settings: the compositor uses Qt's libinput integration, which has no
  configuration or gesture API. Needs libinput to be driven by the compositor itself.
* Colour calibration / ICC profiles: no colour management in the compositor.
* zApps Store: today it is the Debian archive through apt (and `.deb` files). Another catalogue needs its address and format.
