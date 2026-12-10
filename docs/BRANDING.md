# Branding

Official emblem: neon cyan glass "M" inside a segmented circular HUD ring, no text. Primary color **`#00D9F5`**.

## Assets (`assets/branding/`)
| File | Notes |
|---|---|
| `logo-original.png` | Untouched source, 1254×1254, on black. Never edit. |
| `logo-square.png` | Same image (already square); kept as the canonical "on black" file. |
| `logo-transparent.png` | Black background converted to transparency (alpha = brightness, color un-premultiplied). Made for **dark backgrounds**; the glow looks pale on white. |
| `logo-small.png` / `logo-large.png` | 64 px / 1024 px |
| `png/logo-<N>.png`, `png/logo-transparent-<N>.png` | N = 16, 24, 32, 48, 64, 128, 256, 512, 1024 (Lanczos downscale) |
| `logo.svg` | **Not provided.** A faithful vector of this glassy emblem was not attempted; a rough trace would misrepresent it. |

## Where the emblem is used
| Place | How | Status |
|---|---|---|
| Panel launcher button | `MuxLogo` QML component (embedded 64/128/256 px bitmaps) | written, not built |
| Login screen (greeter) | `MuxLogo` overlay above the active theme | written, not built |
| Settings → About, Installer welcome | `MuxLogo` | written, not built |
| Boot splash | Plymouth theme `muxos` (logo + progress bar); activated by the ISO hook, on plain Debian run `sudo plymouth-set-default-theme -R muxos` | written, not tested |
| GRUB menu of installed system | GRUB theme `muxos`, set by `/etc/default/grub.d/10-muxos.cfg` | written, not tested |
| OS icon | `hicolor/<size>/apps/muxos.png`, `/usr/share/pixmaps/muxos.png`, `LOGO=muxos` in os-release | written, not tested |
| **Lock screen** | **intentionally none** — the lock screen is pure black | by design |
| Live ISO boot menu | not themed yet (live-build's own GRUB/syslinux menu) | unsupported |
| Recovery environment | does not exist yet | n/a |

The emblem is raster-only, so it is shipped at fixed sizes; do not upscale beyond 1254 px.
