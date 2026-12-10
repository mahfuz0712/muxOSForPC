# Hardware and service dependencies (Quick Settings)

| Control | Backend (Debian package) | If missing |
|---|---|---|
| Wi-Fi tile | NetworkManager (`network-manager`) over D-Bus | tile dimmed, "Unavailable" |
| Bluetooth tile | BlueZ (`bluez`) over D-Bus; adapter `hci0`–`hci3` | dimmed, "Unavailable" |
| Airplane Mode | Wi-Fi + Bluetooth tiles together; "On" only when every available radio is off | dimmed if neither radio exists |
| Brightness | `/sys/class/backlight/*` + systemd-logind `SetBrightness` (no root needed in a logind session) | slider dimmed, "n/a" |
| Volume | PipeWire via `wpctl` (`wireplumber`) | slider dimmed, "n/a" |
| Battery | `/sys/class/power_supply` | battery line hidden |
| Battery Saver | `power-profiles-daemon` (profile `power-saver` ↔ `balanced`) | dimmed, "Unavailable" |
| Auto-Rotate | tile appears only when `iio-sensor-proxy` reports an accelerometer; rotation itself is **not implemented** | hidden |
| Dark Mode | stored in `[quicksettings] dark_mode` in `mux.conf`; **no light theme exists yet, so it has no visual effect** | - |
| Do Not Disturb | stored in `[quicksettings] do_not_disturb`; **no notification daemon exists yet, so nothing is suppressed yet** | - |
| Night Light | warm colour overlay in the compositor (not gamma/ICC control) | - |

Nothing is faked: unavailable devices are shown as unavailable. State changes arrive through D-Bus `PropertiesChanged`
signals (debounced, 150 ms) with a 15 s fallback poll; there are no extra daemons and no polling subprocesses except `wpctl` every 5 s (existing).
