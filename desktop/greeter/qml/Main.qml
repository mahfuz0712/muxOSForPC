import QtQuick
import QtQuick.Window
import Mux

Window {
    id: win

    visible: true
    visibility: Window.FullScreen
    color: Theme.bg
    title: "muxOS Login"

    // The greeter runs as an unprivileged system user, so only system-wide themes apply here
    // (selected by [greeter] theme in /etc/mux/mux.conf).
    readonly property url themeUrl: {
        const u = LockThemes.urlFor(Config.value("greeter", "theme", "default"))
        return u.toString() !== "" ? u : LockThemes.defaultUrl
    }

    Loader {
        id: loader
        anchors.fill: parent
        source: win.themeUrl
        onStatusChanged: {
            if (status === Loader.Error && source !== LockThemes.defaultUrl)
                source = LockThemes.defaultUrl
        }
    }

    // Login screen only: the emblem sits above whichever theme is active. (The lock screen has no logo.)
    MuxLogo {
        size: 72
        anchors.top: parent.top
        anchors.topMargin: 24
        anchors.horizontalCenter: parent.horizontalCenter
        opacity: 0.9
    }

    Connections {
        target: LockSession
        // greetd starts the session as soon as the greeter exits.
        function onSucceeded() { Qt.quit() }
    }
}
