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
    property bool contextOpen: false
    property point menuPos: Qt.point(0, 0)
    readonly property bool overlayOpen: launcherOpen || quickOpen || powerOpen

    onOverlayOpenChanged: {
        MuxLayer.setInteractive(ow, overlayOpen, true)
        if (overlayOpen) ow.requestActivate()
    }

    function closeOverlays() { launcherOpen = false; quickOpen = false; powerOpen = false; contextOpen = false }

    // Wayfire key bindings (wayfire.ini [command]) write a word into this file; polled here.
    readonly property string requestFile: FileOps.runtimeDir() + "/mux-shell-request"
    property Timer requestPoll: Timer {
        interval: 300; running: true; repeat: true
        onTriggered: {
            if (root.requestFile.length < 20 || !FileOps.exists(root.requestFile)) return
            const w = FileOps.readText(root.requestFile).trim()
            if (w === "") return
            FileOps.writeText(root.requestFile, "")
            if (w === "launcher") { const o = !root.launcherOpen; root.closeOverlays(); root.launcherOpen = o }
        }
    }

    readonly property var contextModel: [
        { id: "new", text: "Create New", icon: "file", submenu: [
            { id: "new-folder", text: "Folder", icon: "folder" },
            { id: "new-text", text: "Text Document", icon: "document" } ] },
        { separator: true },
        { id: "terminal", text: "Open in Terminal", icon: "terminal" },
        { id: "paste", text: "Paste", icon: "paste", shortcut: "Ctrl+V", enabled: FileOps.hasClipboard },
        { separator: true },
        { id: "display", text: "Display Settings", icon: "display" },
        { id: "appearance", text: "Appearance", icon: "settings" },
        { separator: true },
        { id: "about", text: "About This PC", icon: "info" }
    ]
    function runAction(id) {
        switch (id) {
        case "new-folder": FileOps.createFolder(FileOps.desktopPath()); break
        case "new-text": FileOps.createTextFile(FileOps.desktopPath()); break
        case "terminal": ProcessLauncher.openTerminal(FileOps.homePath()); break
        case "paste": FileOps.paste(FileOps.desktopPath()); break
        case "display": ProcessLauncher.openSettings("system"); break
        case "appearance": ProcessLauncher.openSettings("appearance"); break
        case "about": ProcessLauncher.openSettings("about"); break
        }
    }

    property Connections lockHandler: Connections {
        target: SessionActions
        // swaylock + Wayfire's session-lock plugin (see desktop/session/mux-lock)
        function onLockRequested() { root.closeOverlays(); ProcessLauncher.launchProgram("mux-lock") }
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
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (m) => {
                root.closeOverlays()
                if (m.button === Qt.RightButton) { root.menuPos = Qt.point(m.x, m.y); root.contextOpen = true }
            }
        }
        DesktopIcons { x: 24; y: 18 }
        HudMenu {
            visible: root.contextOpen
            x: Math.min(root.menuPos.x, bg.width - width - 8)
            y: Math.min(root.menuPos.y, bg.height - height - 8)
            model: root.contextModel
            onTriggered: (e) => { root.contextOpen = false; root.runAction(e.id) }
        }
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
        // Fixed-size layer surface; the dock inside grows and shrinks as apps start and stop. (A surface that is
        // resized after it is mapped was not honoured by the compositor: the dock came up empty.)
        width: Math.min(1200, Screen.width > 0 ? Screen.width : 1200)
        height: 82
        color: "transparent"
        visible: false
        Component.onCompleted: { MuxLayer.configure(dw, "dock", 82); visible = true }

        Dock {
            id: dockItem
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            shell: root.taskShell
            onLauncherToggled: root.launcherOpen = !root.launcherOpen
            onShowDesktopRequested: { const m = root.taskShell.surfaces; for (let i = 0; i < m.count; ++i) m.setProperty(i, "minimized", true) }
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

    // ---- Night Light: click-through warm tint over everything (colour overlay, not gamma) ----
    property Window tintWin: Window {
        id: tw
        color: QuickSettings.nightLight ? Qt.rgba(1, 0.6, 0.24, 0.16) : "transparent"
        // Mapped only while Night Light is on: an idle full-screen transparent buffer costs RAM for nothing.
        visible: false
        Component.onCompleted: { MuxLayer.configure(tw, "tint"); visible = Qt.binding(function () { return QuickSettings.nightLight }) }
        onVisibleChanged: if (visible) MuxLayer.setInteractive(tw, false)
    }
}
