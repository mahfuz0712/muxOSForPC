# Wallpapers

muxOS ships five wallpapers in `/usr/share/mux/wallpapers`, **replacing Debian's default collection** in the image.

| File | Name in Settings |
|---|---|
| `muxos-milky-way.png` | milky way (**default**) |
| `muxos-moon.png` | moon |
| `muxos-mars.png` | mars |
| `muxos-circuit-board.png` | circuit board |
| `muxos-alien-warship.png` | alien warship |

## Sources and sizes
* `assets/wallpapers/originals/` — the supplied images, unmodified (1672×941).
* `assets/wallpapers/*.png` — what ships: 1920×1080, 16:9. Made with Lanczos scaling (×1.148) and a **1-pixel center crop** (the
  source is 0.05 % off 16:9); no stretching. Because the originals are smaller than 1080p, scaling adds no real detail — supply
  larger sources if you need true 1080p+ sharpness.

## Debian's wallpapers
Not deleted from anywhere. The image build (`distro/`) pins `desktop-base` to priority −1 while packages are installed
(`config/includes.chroot_before_packages/etc/apt/preferences.d/`), so Debian's wallpaper package is not pulled in; the pin is removed at
the end of the build, so `apt install desktop-base` still works for anyone who wants it. A hook warns if something dragged it in anyway.

## Choosing
**Settings → Appearance**: click a thumbnail to preview it large, then **Apply**. The choice is stored in `~/.config/mux/mux.conf`
(`[appearance] wallpaper=`) and used at every login. Default for new users: `/etc/mux/mux.conf`.
Add your own by dropping an image into `~/.local/share/mux/wallpapers/` (shown automatically; user files shadow system files of the same name).

## Lock screen
Independent of wallpapers: the default lock screen is pure black and does not read `appearance.wallpaper`.
All wallpapers work offline (files only). Images are decoded only when Settings is open or when the desktop starts.
