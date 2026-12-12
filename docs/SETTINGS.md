# Settings app

`mux-settings` pages and what is behind each one. Anything that cannot work on a given machine shows an **unavailable** state;
nothing is faked.

| Page | Backend | Notes |
|---|---|---|
| Appearance | files in `/usr/share/mux/wallpapers`, `~/.config/mux/mux.conf` | wallpaper, style, lock-screen theme |
| Display | logind `SetBrightness` / sysfs backlight, Night Light overlay | brightness only on machines with a backlight; no resolution or rotation yet |
| Network | `nmcli` (NetworkManager) | Wi-Fi on/off, scan, connect (saved or with password), Ethernet connect/disconnect, IPv4 automatic or manual |
| Bluetooth | `bluetoothctl` (BlueZ) | power, scan, pair (no-PIN devices), connect, forget. **Nearby Share is unavailable**: Debian has no such service |
| Sound | PipeWire `wpctl` | output volume/mute, output and input device, microphone volume/mute. No equalizer yet |
| Mouse & Touchpad | `[input]` in `mux.conf` | **stored only**, not applied: Qt's compositor has no libinput configuration, applying it is open work |
| Power & Lock | power-profiles-daemon (D-Bus), UPower | performance / balanced / power saving; a mode the hardware does not offer is reported |
| Devices & Drivers | `lspci -nnk`, `lsusb`, `mux-system-helper driver-install`, `fwupd` | shows the kernel driver per network/graphics/audio device; installs Debian firmware/driver packages from a fixed whitelist |
| Software | `apt-cache`, `mux-system-helper apt-*` / `deb-install` | search, install, remove, update, upgrade, install a `.deb` file (through apt, so dependencies resolve) |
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
