# Lock screen themes

A theme is a directory with a `Main.qml` (and optional `metadata.json`) in any of
`~/.local/share/mux/lockscreens/<name>/`, `/etc/mux/lockscreens/`, `/usr/local/share/mux/lockscreens/`, `/usr/share/mux/lockscreens/`.
Pick it in **Settings → Appearance → Lock screen**, or set `[lockscreen] theme=<name>` in `~/.config/mux/mux.conf`.

Root item: any `Item`. Use `import Mux`:
```qml
import QtQuick
import Mux
Rectangle {
    color: "black"
    Text { text: Qt.formatTime(new Date(), "hh:mm"); color: Theme.accent; anchors.centerIn: parent }
    // LockSession.authenticate(password) → LockSession.succeeded() / LockSession.failed()
    // LockSession.users, LockSession.userName
}
```
A theme that fails to load falls back to `default`. The built-in lock screen is **pure black** and never shows a wallpaper.
