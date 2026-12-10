# Desktop architecture

```
 greetd ──► cage ──► mux-greeter        (login; talks greetd JSON IPC on $GREETD_SOCK)
    │
    └─ on success: mux-session ──► muxwm  (Qt Wayland compositor, KMS via eglfs)
                                    ├─ shell: panel, dock, launcher, power menu, desktop icons
                                    ├─ window frames (server-side decorations)
                                    ├─ lock layer (loads the active lock screen theme)
                                    └─ clients: mux-files, mux-terminal, mux-notepad, mux-settings, Firefox, …
```

* **One QML module (`Mux`)** holds the theme, HUD widgets, icons and C++ singletons (`Config`, `SystemStatus`,
  `FileOps`, `LockSession`, …). Every program links it, so the look is defined once.
* **Config**: `~/.config/mux/mux.conf` over `/etc/mux/mux.conf`, watched live.
* **Lock screen**: QML theme directories, loaded at runtime; failures fall back to the default. Authentication is PAM
  (`mux-lock` service) in-session and greetd IPC in the greeter. See [LOCKSCREEN_THEMES.md](LOCKSCREEN_THEMES.md).
* **Quick Settings**: `QuickSettingsPanel.qml` (presentation) → `QuickSettings` C++ singleton → D-Bus (NetworkManager, BlueZ, logind, power-profiles-daemon). Opened from the status area of the top panel; closes on Escape or outside click. See [HARDWARE.md](HARDWARE.md).
* **Terminal**: libvterm + forkpty, painted by a `QQuickPaintedItem`.
* **No XWayland yet**: X11-only applications do not run. Planned: `xwayland-satellite`.

License note: Qt Wayland Compositor is GPL-3/commercial, so the whole project is GPL-3.0-or-later.
