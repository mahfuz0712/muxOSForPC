import QtQuick
import QtQuick.Window
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell
import Mux

WaylandCompositor {
    id: comp

    socketName: "mux-wayland-0"

    // Running inside another desktop (development) -> window instead of fullscreen KMS output.
    readonly property bool nested: Qt.platform.pluginName === "wayland" || Qt.platform.pluginName === "xcb"
    property bool locked: false

    Component.onCompleted: ProcessLauncher.waylandDisplay = socketName

    Connections {
        target: SessionActions
        function onLockRequested() { comp.lock() }
    }
    Connections {
        target: LockSession
        function onSucceeded() { comp.locked = false }
    }
    IdleMonitor {
        timeoutSeconds: Config.lockTimeoutMinutes * 60
        enabled: Config.lockTimeoutMinutes > 0 && !comp.locked
        onIdle: comp.lock()
    }

    function lock() {
        // Take keyboard focus away from any client so keystrokes reach the lock screen only.
        comp.defaultSeat.keyboardFocus = null
        comp.locked = true
    }

    // One entry per toplevel window; roles are used by MuxShell, WindowFrame and TaskTabs.
    ListModel { id: surfaces }

    XdgDecorationManagerV1 {
        preferredMode: XdgToplevel.ServerSideDecoration
    }

    XdgShell {
        onToplevelCreated: (toplevel, xdgSurface) =>
            surfaces.append({ shellSurface: xdgSurface, appId: "", minimized: false, zOrder: 0 })
    }

    WaylandOutput {
        sizeFollowsWindow: true
        window: Window {
            id: win
            width: 1280
            height: 800
            visible: true
            visibility: comp.nested ? Window.Windowed : Window.FullScreen
            title: "MUX Desktop"
            color: "black"

            MuxShell {
                anchors.fill: parent
                compositor: comp
                surfaces: surfaces
                locked: comp.locked
            }
        }
    }
}
