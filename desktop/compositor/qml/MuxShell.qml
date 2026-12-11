import QtQuick
import Mux

// The whole desktop: wallpaper, icons, windows, panel, dock, launcher, menus, lock screen.
Item {
    id: root

    required property var compositor
    required property var surfaces      // ListModel from Main.qml
    required property bool locked

    property int zTop: 1
    property bool launcherOpen: false
    property bool powerOpen: false
    property bool quickOpen: false
    property bool contextOpen: false
    property point menuPos: Qt.point(0, 0)

    readonly property int panelHeight: Theme.panelHeight
    readonly property int dockReserve: 96
    readonly property int workHeight: height - panelHeight - dockReserve
    readonly property bool overlayOpen: launcherOpen || powerOpen || contextOpen || quickOpen

    focus: true

    // ---- window management helpers ------------------------------------------------------------
    function raiseWindow(i) {
        const s = surfaces.get(i)
        if (!s || (s.zOrder === zTop && !s.minimized))
            return
        surfaces.setProperty(i, "minimized", false)
        zTop += 1
        surfaces.setProperty(i, "zOrder", zTop)
    }
    function topIndex() {
        let best = -1, bestZ = -1
        for (let i = 0; i < surfaces.count; i++) {
            const s = surfaces.get(i)
            if (!s.minimized && s.zOrder > bestZ) { best = i; bestZ = s.zOrder }
        }
        return best
    }
    function showDesktop() {
        for (let i = 0; i < surfaces.count; i++)
            surfaces.setProperty(i, "minimized", true)
    }
    function closeTop() {
        const i = topIndex()
        if (i >= 0) surfaces.get(i).shellSurface.toplevel.sendClose()
    }
    function cycleWindows() {
        // bring the lowest visible window to the front (Alt+Tab)
        let lowest = -1, lowestZ = 1e12
        for (let i = 0; i < surfaces.count; i++) {
            const s = surfaces.get(i)
            if (!s.minimized && s.zOrder < lowestZ) { lowest = i; lowestZ = s.zOrder }
        }
        if (lowest >= 0) raiseWindow(lowest)
    }
    function closeOverlays() {
        launcherOpen = false
        powerOpen = false
        contextOpen = false
        quickOpen = false
    }
    function fillFor(style) {
        switch (style) {
        case "fit": return Image.PreserveAspectFit
        case "stretch": return Image.Stretch
        case "center": return Image.Pad
        case "tile": return Image.Tile
        default: return Image.PreserveAspectCrop
        }
    }

    // ---- desktop context menu -----------------------------------------------------------------
    readonly property var contextModel: [
        { id: "new", text: "Create New", icon: "file", submenu: [
            { id: "new-folder", text: "Folder", icon: "folder" },
            { id: "new-text", text: "Text Document", icon: "document" } ] },
        { separator: true },
        { id: "terminal", text: "Open in Terminal", icon: "terminal" },
        { id: "paste", text: "Paste", icon: "paste", shortcut: "Ctrl+V", enabled: FileOps.hasClipboard },
        { separator: true },
        { id: "display", text: "Display Settings", icon: "display" },
        { id: "appearance", text: "Appearance", icon: "settings", submenu: [
            { id: "appearance", text: "Wallpaper", icon: "palette" },
            { id: "appearance", text: "Lock Screen", icon: "lock" } ] },
        { separator: true },
        { id: "desktop", text: "Desktop Settings", icon: "multitask" },
        { id: "about", text: "About This PC", icon: "info" }
    ]

    function runAction(id) {
        switch (id) {
        case "new-folder": FileOps.createFolder(FileOps.desktopPath()); break
        case "new-text": FileOps.createTextFile(FileOps.desktopPath()); break
        case "terminal": ProcessLauncher.openTerminal(FileOps.homePath()); break
        case "paste": FileOps.paste(FileOps.desktopPath()); break
        case "display": ProcessLauncher.openSettings("system"); break
        case "appearance":
        case "desktop": ProcessLauncher.openSettings("appearance"); break
        case "about": ProcessLauncher.openSettings("about"); break
        }
    }

    // ---- global shortcuts -------------------------------------------------------------------
    Shortcut { enabled: !root.locked; sequences: ["Meta+L", "Ctrl+Alt+L"]; onActivated: SessionActions.lock() }
    Shortcut { enabled: !root.locked; sequences: ["Ctrl+Alt+T", "Meta+T"]; onActivated: ProcessLauncher.openTerminal() }
    Shortcut { enabled: !root.locked; sequence: "Meta+D"; onActivated: root.showDesktop() }
    Shortcut { enabled: !root.locked; sequences: ["Meta+Space", "Ctrl+/"]; onActivated: root.launcherOpen = !root.launcherOpen }
    Shortcut { enabled: !root.locked; sequence: "Alt+F4"; onActivated: root.closeTop() }
    Shortcut { enabled: !root.locked; sequence: "Alt+Tab"; onActivated: root.cycleWindows() }
    Shortcut { enabled: root.overlayOpen && !root.locked; sequence: "Escape"; onActivated: root.closeOverlays() }

    // ---- wallpaper + desktop surface --------------------------------------------------------
    Rectangle { anchors.fill: parent; color: Theme.bg }
    Image {
        anchors.fill: parent
        source: Config.wallpaper !== "" ? "file://" + Config.wallpaper : ""
        asynchronous: true
        fillMode: root.fillFor(Config.wallpaperStyle)
        sourceSize: Qt.size(root.width, root.height)
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: (m) => {
            root.closeOverlays()
            if (m.button === Qt.RightButton) {
                root.menuPos = Qt.point(m.x, m.y)
                root.contextOpen = true
            }
        }
    }

    DesktopIcons {
        x: 24
        y: root.panelHeight + 18
    }

    // ---- application windows ----------------------------------------------------------------
    Item {
        id: windowLayer
        anchors.fill: parent
        enabled: !root.locked

        Repeater {
            model: root.surfaces
            delegate: WindowFrame {
                shell: root
            }
        }
    }

    // ---- chrome -----------------------------------------------------------------------------
    Panel {
        z: 1000000
        width: parent.width
        shell: root
        quickSettingsOpen: root.quickOpen
        onLauncherToggled: root.launcherOpen = !root.launcherOpen
        onQuickSettingsToggled: { const o = !root.quickOpen; root.closeOverlays(); root.quickOpen = o }
    }

    QuickSettingsPanel {
        z: 1000001
        visible: root.quickOpen
        onCloseRequested: root.quickOpen = false
        onPowerRequested: { root.quickOpen = false; root.powerOpen = true }
    }

    Dock {
        z: 1000000
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        onLauncherToggled: root.launcherOpen = !root.launcherOpen
        onShowDesktopRequested: root.showDesktop()
    }

    Launcher {
        z: 1000001
        visible: root.launcherOpen
        onCloseRequested: root.launcherOpen = false
        onPowerRequested: { root.launcherOpen = false; root.powerOpen = true }
    }

    PowerMenu {
        z: 1000002
        visible: root.powerOpen
        onCloseRequested: root.powerOpen = false
    }

    HudMenu {
        z: 1000003
        visible: root.contextOpen
        x: Math.min(root.menuPos.x, root.width - width - 8)
        y: Math.min(root.menuPos.y, root.height - height - 8)
        model: root.contextModel
        onTriggered: (e) => {
            root.contextOpen = false
            root.runAction(e.id)
        }
    }

    // Night Light: warm tint over everything except the lock screen. (Colour overlay, not gamma control.)
    Rectangle {
        z: 1900000
        anchors.fill: parent
        visible: QuickSettings.nightLight && !root.locked
        color: "#ff9a3c"
        opacity: 0.16
        enabled: false
    }

    LockLayer {
        z: 2000000
        anchors.fill: parent
        active: root.locked
    }
}
