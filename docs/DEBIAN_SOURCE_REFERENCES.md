# Debian source references

Levels: **R** reference identified · **S** source inspected · **A** API understood · **I** integration implemented · **T** integration tested.
Honest status: no Debian package *source* has been read in this repository's development sessions yet (the development
environment has no access to sources.debian.org). Entries below are R/A from documentation knowledge; **T** means verified by
CI or a real run.

| Package (source) | Purpose in muxOS | Used by | Level | Notes |
|---|---|---|---|---|
| network-manager | Wi-Fi state/enable, airplane | `QuickSettings` (D-Bus `org.freedesktop.NetworkManager`: `WirelessEnabled`, `WirelessHardwareEnabled`, `GetDevices`, Device `DeviceType`/`State`, Wireless `ActiveAccessPoint`, AccessPoint `Ssid`) | R, A, I | not hardware-tested |
| bluez | Bluetooth power | `QuickSettings` (`org.bluez.Adapter1.Powered` on `/org/bluez/hci0..3`) | R, A, I | adapter discovery probes hci0–hci3, not ObjectManager |
| systemd (logind) | brightness write without root | `Session.SetBrightness("backlight", name, value)` on `/org/freedesktop/login1/session/auto` | R, A, I | not hardware-tested |
| power-profiles-daemon | Battery Saver | `ActiveProfile` (`power-saver`/`balanced`) on `org.freedesktop.UPower.PowerProfiles` or legacy `net.hadess.PowerProfiles` | R, A, I | not hardware-tested |
| iio-sensor-proxy | Auto-rotate availability | `net.hadess.SensorProxy.HasAccelerometer` | R, I | rotation itself not implemented |
| pipewire / wireplumber | volume | `wpctl get-volume/set-volume/set-mute` | R, I, T(partly: parse only) | |
| greetd, cage | login | `desktop/greeter`, `distro/` | R, I | not run |
| live-build, live-boot, live-config | ISO | `distro/` | R, I | CI builds exercise it |
| polkit | root helper authorization | package names `polkitd`, `pkexec` (**`policykit-1` no longer exists in trixie**) | T (CI apt error) | |
| qt6-wayland | Qt Wayland client plugins | runtime dep (**`libqt6waylandeglclienthwintegration6` does not exist in trixie**) | T (CI apt error) | |

Licensing: all of the above are used as services/libraries through their public interfaces; no source is copied into this repository.
Update this table only when a package's source or API docs have actually been read.
