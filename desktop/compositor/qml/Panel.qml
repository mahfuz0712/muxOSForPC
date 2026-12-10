import QtQuick
import QtQuick.Shapes
import Mux

// Top bar: app-grid button, running-window tab, status cluster.
Item {
    id: panel

    required property var shell
    signal launcherToggled()

    height: Theme.panelHeight

    readonly property real lineY: 34
    readonly property real tabX: 108
    readonly property real tabWidth: Math.max(96, tabs.implicitWidth + 36)

    Shape {
        anchors.fill: parent
        antialiasing: true
        ShapePath {
            strokeColor: Qt.rgba(0, 0.9, 1, 0.16)
            strokeWidth: 7
            fillColor: "transparent"
            PathPolyline { path: panel.linePath }
        }
        ShapePath {
            strokeColor: Theme.accent
            strokeWidth: 1.5
            fillColor: "transparent"
            PathPolyline { path: panel.linePath }
        }
    }

    readonly property var linePath: [
        Qt.point(0, lineY),
        Qt.point(78, lineY),
        Qt.point(tabX, 7),
        Qt.point(tabX + tabWidth, 7),
        Qt.point(tabX + tabWidth + 20, lineY),
        Qt.point(Math.max(tabX + tabWidth + 40, status.x - 24), lineY)
    ]

    HudIcon {
        id: gridButton
        name: "apps"
        size: 28
        x: 22
        y: 6
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            onClicked: panel.launcherToggled()
        }
    }
    HudSeparator { vertical: true; x: 64; y: 8; height: 22 }

    TaskTabs {
        id: tabs
        x: panel.tabX + 18
        y: 12
        shell: panel.shell
    }

    StatusCluster {
        id: status
        anchors.right: parent.right
        anchors.rightMargin: 28
        y: 12
        hasBattery: SystemStatus.hasBattery
        batteryPercent: SystemStatus.batteryPercent
        charging: SystemStatus.charging
        networkUp: SystemStatus.networkUp
        wifi: SystemStatus.wifi
        muted: SystemStatus.muted
    }
}
