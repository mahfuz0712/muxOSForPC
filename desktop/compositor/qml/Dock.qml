import QtQuick
import Mux

HudFrame {
    id: dock

    signal launcherToggled()
    signal showDesktopRequested()

    cutTL: 16
    cutTR: 16
    cutBL: 0
    cutBR: 0
    fillColor: Qt.rgba(0, 0.02, 0.03, 0.92)
    width: row.width + 40
    height: 76

    readonly property var items: [
        { icon: "apps", tip: "Applications", action: "launcher" },
        { icon: "folder", tip: "Files", action: "files" },
        { icon: "terminal", tip: "Terminal", action: "terminal" },
        { icon: "globe", tip: "Web Browser", action: "browser" },
        { icon: "store", tip: "Software", action: "store" },
        { icon: "settings", tip: "Settings", action: "settings" },
        { separator: true },
        { icon: "display", tip: "Show Desktop", action: "desktop" }
    ]

    function run(action) {
        switch (action) {
        case "launcher": launcherToggled(); break
        case "files": ProcessLauncher.openFolder(FileOps.homePath()); break
        case "terminal": ProcessLauncher.openTerminal(); break
        case "browser": ProcessLauncher.openBrowser(); break
        case "store": ProcessLauncher.openSoftwareStore(); break
        case "settings": ProcessLauncher.openSettings(); break
        case "desktop": showDesktopRequested(); break
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 4
        spacing: 14

        Repeater {
            model: dock.items
            delegate: Item {
                required property var modelData
                width: modelData.separator ? 1 : 52
                height: 52

                HudSeparator {
                    visible: modelData.separator === true
                    vertical: true
                    height: 44
                    anchors.centerIn: parent
                }
                Rectangle {
                    visible: !modelData.separator
                    anchors.fill: parent
                    color: ma.pressed ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
                }
                HudIcon {
                    visible: !modelData.separator
                    name: modelData.icon || ""
                    size: 34
                    anchors.centerIn: parent
                }
                MouseArea {
                    id: ma
                    visible: !modelData.separator
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: dock.run(modelData.action)
                }
            }
        }
    }
}
