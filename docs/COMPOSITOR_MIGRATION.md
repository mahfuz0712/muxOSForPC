# Compositor migration: Qt compositor -> Wayfire (wlroots) + MUX shell

## Why

The first muxOS desktop (`muxwm`) is a Qt Wayland Compositor. Qt's compositor stack cannot do, and will not get:

| Need | Qt compositor | wlroots compositor (Wayfire) |
|---|---|---|
| X11 apps (xterm, airgeddon, many tools) | no XWayland support | XWayland built in |
| Touchpad tap-to-click, natural scroll, speed, gestures | no libinput configuration or gesture API (libinput's tap default is off) | libinput configured per device in `wayfire.ini`; swipe/pinch gestures |
| GPU path on real hardware | eglfs + Qt scene graph for everything | wlroots renderer; shell is plain clients |
| Everything else Debian already ships | re-implemented here | reused |

This follows the project rule: use Debian's package where one exists, write our own code only for the MUX look and behaviour.

## Target

```
greetd -> mux-greeter (cage, already)  -> login -> mux-session
mux-session -> wayfire (Debian package, config in /usr/share/mux/wayfire.ini)
                 ├─ XWayland, libinput config, gestures, snapping (grid), window rules   (Debian / config)
                 └─ mux-shell  (our Qt/QML process, layer-shell surfaces via layer-shell-qt, in Debian)
                       ├─ panel   (top, exclusive zone)           <- today's Panel.qml
                       ├─ dock    (bottom, exclusive zone)        <- today's Dock.qml
                       ├─ desktop (background layer: wallpaper + icons)
                       ├─ overlays: launcher, quick settings, power menu  (overlay layer, keyboard on demand)
                       └─ lock    (ext-session-lock-v1; theme loaded as today)
```

Window list, minimize and activate for the dock use `wlr-foreign-toplevel-management`, which Wayfire implements.
The apps (`mux-files`, `mux-settings`, `mux-terminal`, ...) are ordinary Wayland clients and do not change.
Window frames: Wayfire's decoration plugin with MUX colours, border and title height. The chamfered HUD frame becomes
a simpler frame; exact chamfers are not possible with server decorations in Wayfire.

## Stages (each stage must boot and be usable)

1. **Spike (CI):** Wayfire + XWayland + xterm run headless in the live image; screenshot via `grim`. Proves the Debian packages work together.
2. **Session:** `mux-session` can start Wayfire instead of `muxwm` (choice in `mux.conf` `[session] compositor=`). `wayfire.ini` with libinput (tap, natural scroll), grid snapping, keybinds, MUX decoration colours, XWayland.
3. **mux-shell:** panel + dock + desktop + launcher + quick settings as layer-shell windows. Taskbar through foreign-toplevel.
4. **Lock screen** through ext-session-lock; settings pages write `wayfire.ini` (touchpad, display via `wlr-randr`/`kanshi`-style output config).
5. Remove `muxwm` once stage 3-4 are verified on real hardware.

Stages 2-3 are done and verified in QEMU (see STATUS.md, round 4): Wayfire + mux-shell is the default session; muxwm is the fallback.

## Status

See [STATUS.md](STATUS.md). Nothing in stages 2-5 is claimed until it has been run.
