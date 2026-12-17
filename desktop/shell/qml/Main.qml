import QtQuick
import QtQuick.Window
import Mux
import MuxShell

// Root object: four layer-shell windows (background, panel, dock, overlay).
QtObject {
    id: root

    property bool launcherOpen: false
    property bool quickOpen: false
    property bool powerOpen: false
    readonly property bool overlayOpen: launcherOpen || quickOpen || powerOpen

    onOverlayOpenChanged: {
        MuxLayer.setInteractive(ow, overlayOpen)
        if (overlayOpen) ow.requestActivate()
    }
    onLockedChanged: if (locked) lw.requestActivate()

    function closeOverlays() { launcherOpen = false; quickOpen = false; powerOpen = false }

    property bool locked: false
    // Super+L (Wayfire [command]) writes "1" to this file; polled here.
    readonly property string lockRequestFile: FileOps.runtimeDir() + "/mux-lock-request"
    property Timer lockPoll: Timer {
        interval: 400; running: true; repeat: true
        onTriggered: {
            if (root.lockRequestFile.length > 20 && FileOps.exists(root.lockRequestFile)
                    && FileOps.readText(root.lockRequestFile).trim() === "1") {
                FileOps.writeText(root.lockRequestFile, "0")
                SessionActions.lock()
            }
        }
    }
    property Connections lockHandler: Connections {
        target: SessionActions
        function onLockRequested() { root.closeOverlays(); root.locked = true }
    }
    property Connections unlockHandler: Connections {
        target: LockSession
        function onSucceeded() { root.locked = false }
    }

    // Task tabs: window list comes from Wayfire's IPC (see WayfireIpc.cpp). The model has the same
    // shape the compositor shell used, so TaskTabs.qml is shared.
    property QtObject taskShell: QtObject {
        id: ts
        property int zTop: 1
        property bool syncing: false
        property ListModel surfaces: ListModel {
            onDataChanged: (tl, br, roles) => {
                if (ts.syncing) return
                for (let i = tl.row; i <= br.row; ++i)
                    WayfireIpc.setMinimized(get(i).viewId, get(i).minimized)
            }
        }
        function raiseWindow(i) {
            const it = surfaces.get(i)
            if (it.minimized) WayfireIpc.setMinimized(it.viewId, false)
            WayfireIpc.focus(it.viewId)
        }
        property Connections ipc: Connections {
            target: WayfireIpc
            function onViewsChanged() {
                ts.syncing = true
                const v = WayfireIpc.views
                ts.surfaces.clear()
                for (let i = 0; i < v.length; ++i)
                    ts.surfaces.append({ viewId: v[i].id, shellSurface: 0, appId: v[i].appId,
                                         minimized: v[i].minimized, zOrder: v[i].activated ? 1 : 0 })
                ts.syncing = false
            }
        }
    }

    // ---- wallpaper + desktop icons ----
    property Window background: Window {
        id: bg
        color: Theme.bg
        visible: false
        Component.onCompleted: { MuxLayer.configure(bg, "background"); visible = true }

        Image {
            anchors.fill: parent
            source: Config.wallpaper !== "" ? "file://" + Config.wallpaper : ""
            asynchronous: true
            fillMode: {
                switch (Config.wallpaperStyle) {
                case "fit": return Image.PreserveAspectFit
                case "stretch": return Image.Stretch
                case "center": return Image.Pad
                case "tile": return Image.Tile
                default: return Image.PreserveAspectCrop
                }
            }
            sourceSize: Qt.size(bg.width, bg.height)
        }
        MouseArea { anchors.fill: parent; onPressed: root.closeOverlays() }
        DesktopIcons { x: 24; y: 18 }
    }

    // ---- top panel ----
    property Window panelWin: Window {
        id: pw
        height: Theme.panelHeight
        color: "transparent"
        visible: false
        Component.onCompleted: { MuxLayer.configure(pw, "panel", Theme.panelHeight); visible = true }

        Panel {
            width: pw.width
            shell: root.taskShell
            quickSettingsOpen: root.quickOpen
            onLauncherToggled: root.launcherOpen = !root.launcherOpen
            onQuickSettingsToggled: { const o = !root.quickOpen; root.closeOverlays(); root.quickOpen = o }
        }
    }

    // ---- dock ----
    property Window dockWin: Window {
        id: dw
        width: dockItem.width
        height: dockItem.height
        color: "transparent"
        visible: false
        Component.onCompleted: { MuxLayer.configure(dw, "dock", 82); visible = true }

        Dock {
            id: dockItem
            onLauncherToggled: root.launcherOpen = !root.launcherOpen
        }
    }

    // ---- overlay: launcher, quick settings, power menu (mapped only while one is open) ----
    property Window overlayWin: Window {
        id: ow
        color: "transparent"
        visible: false
        Component.onCompleted: { MuxLayer.configure(ow, "overlay"); visible = true; MuxLayer.setInteractive(ow, false) }

        QuickSettingsPanel {
            visible: root.quickOpen
            onCloseRequested: root.quickOpen = false
            onPowerRequested: { root.quickOpen = false; root.powerOpen = true }
        }
        Launcher {
            visible: root.launcherOpen
            onCloseRequested: root.launcherOpen = false
            onPowerRequested: { root.launcherOpen = false; root.powerOpen = true }
        }
        PowerMenu {
            visible: root.powerOpen
            onCloseRequested: root.powerOpen = false
        }
    }

    // ---- lock screen: full-screen overlay with exclusive keyboard, pure black theme from LockThemes ----
    // The window is only mapped while locked (exclusive keyboard focus is granted on map); its QML is
    // loaded at startup so locking is instant.
    property Window lockWin: Window {
        id: lw
        color: "black"
        visible: false
        Component.onCompleted: MuxLayer.configure(lw, "lock")
        Binding { target: lw; property: "visible"; value: root.locked }
        LockLayer { anchors.fill: parent; active: true }
    }
}
