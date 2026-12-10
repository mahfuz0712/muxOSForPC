<p align="center"><img src="assets/branding/png/logo-transparent-256.png" width="160" alt="muxOS emblem"></p>

# muxOS for PC

**muxOS is a Debian-based operating system** for x86_64 laptops and desktops, with its own desktop
environment, login screen, lock screen and core apps in the **MUX** design language (neon-cyan HUD on black).

> muxOS is to Debian what Kali Linux or Ubuntu are to Debian: a distribution built *on* Debian 13 "trixie".
> `apt` works, Debian packages run, and the base system is Debian's. See [docs/DEBIAN_BASED.md](docs/DEBIAN_BASED.md).

**Status: v0.1 scaffold. Nothing here has been run on real hardware yet.** See [docs/STATUS.md](docs/STATUS.md)
for exactly what is written, built and tested.

## What is in this repository

| Path | What |
|---|---|
| `desktop/lib` | `Mux` QML module: theme, HUD widgets, icons, C++ helpers shared by every MUX program |
| `desktop/compositor` | `muxwm` — Qt Wayland compositor with the integrated shell (panel, dock, launcher, windows) |
| `desktop/greeter` | `mux-greeter` — login screen for [greetd](https://sr.ht/~kennylevinsen/greetd/) |
| `desktop/lockscreen` | Lock screen themes (QML, user-modifiable) |
| `desktop/session` | Session script, Wayland session file, PAM service, default config |
| `apps/` | Files, Terminal, Notepad, Calculator, Settings |
| `installer/` | Graphical installer + privileged helper |
| `distro/` | Debian live-build definition of the ISO |
| `debian/` | Debian packaging (`mux-desktop`, `mux-apps`, `mux-installer`, `muxos-branding`, `muxos-desktop`) |
| `docs/` | Documentation (start at [docs/README.md](docs/README.md)) |
| `.github/workflows` | CI and ISO build |

## Quick start (developers)

```bash
# Debian 13 / trixie
sudo apt install build-essential cmake ninja-build pkg-config qt6-base-dev qt6-declarative-dev \
  qt6-declarative-dev-tools qt6-wayland-dev qt6-wayland-dev-tools libqt6waylandcompositor6 \
  libvterm-dev libpam0g-dev libgl-dev libegl-dev qml6-module-*
cmake -S . -B build -G Ninja -DMUX_BUILD_TESTS=ON
cmake --build build
scripts/dev-run-nested.sh        # runs the shell in a window on your current desktop
```

Build the ISO: [docs/BUILDING.md](docs/BUILDING.md) or run the **Build ISO** workflow in GitHub Actions.

## License

GPL-3.0-or-later (required because Qt Wayland Compositor is GPL-3/commercial only). Debian packages keep their own licenses.
