import QtQuick
import QtQuick.Shapes
import Mux

// Top bar: app-grid button, running-window tab, status cluster.
Item {
    id: panel

    required property var shell
    signal launcherToggled()
    signal quickSettingsToggled()
    property bool quickSettingsOpen: false

    height: Theme.panelHeight

    readonly property real lineY: 34
    readonly property real tabX: 108
    readonly property real tabWidth: Math.max(96, tabs.width + 36)

    Shape {
        anchors.fill: parent
        antialiasing: true
        ShapePath {
            strokeColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, Theme.glowAlpha)
            strokeWidth: Theme.glowStrength > 0 ? 7 : 0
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

    MuxLogo {
        id: gridButton
        size: 36
        x: 20
        y: 2
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            onClicked: panel.launcherToggled()
        }
    }
    HudSeparator { vertical: true; x: 64; y: 8; height: 22 }

    // CPU / RAM usage (replaces the old running-window tabs; running windows live in the dock)
    ResourceMeter {
        id: tabs
        x: panel.tabX + 18
        y: 10
    }

    StatusCluster {
        id: status
        anchors.right: parent.right
        anchors.rightMargin: 52
        y: 12
        hasBattery: SystemStatus.hasBattery
        batteryPercent: SystemStatus.batteryPercent
        charging: SystemStatus.charging
        networkUp: SystemStatus.networkUp
        wifi: SystemStatus.wifi
        muted: SystemStatus.muted
        showDate: true
        bluetoothOn: QuickSettings.bluetoothAvailable && QuickSettings.bluetoothEnabled
    }

    // The whole status area opens Quick Settings.
    MouseArea {
        anchors.fill: status
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.quickSettingsToggled()
        Accessible.role: Accessible.Button
        Accessible.name: "Quick Settings"
    }
    HudIcon {
        anchors.left: status.right
        anchors.leftMargin: 4
        anchors.verticalCenter: status.verticalCenter
        name: "chevron-down"
        size: 18
        rotation: panel.quickSettingsOpen ? 180 : 0
    }
}
