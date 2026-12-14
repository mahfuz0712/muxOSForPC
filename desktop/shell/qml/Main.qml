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

    function closeOverlays() { launcherOpen = false; quickOpen = false; powerOpen = false }

    property Connections lockHandler: Connections {
        target: SessionActions
        // Screen lock under Wayfire: swaylock (ext-session-lock, PAM). Pure black, no wallpaper.
        function onLockRequested() { ProcessLauncher.launchProgram("swaylock", ["-f", "-c", "000000", "--indicator-radius", "80", "--ring-color", Config.accentColor, "--key-hl-color", Config.accentColor]) }
    }

    // Stand-in for the compositor's window list until wlr-foreign-toplevel is wired up (stage 4).
    property QtObject taskShell: QtObject {
        property int zTop: 1
        property ListModel surfaces: ListModel {}
        function raiseWindow(i) {}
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
        Component.onCompleted: MuxLayer.configure(ow, "overlay")

        Binding { target: ow; property: "visible"; value: root.overlayOpen }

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
}
