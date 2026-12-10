import QtQuick

// Right-hand side of the panel (and lock screen): keyboard, network, volume, battery, clock.
Row {
    id: root

    property bool showClock: true
    property bool showVolume: true
    property bool hasBattery: false
    property int batteryPercent: 0
    property bool charging: false
    property bool networkUp: false
    property bool wifi: false
    property bool muted: false
    property bool showDate: false
    property bool bluetoothOn: false
    property date now: new Date()

    spacing: 14
    height: 28

    Timer {
        interval: 1000
        running: root.showClock
        repeat: true
        onTriggered: root.now = new Date()
    }

    HudIcon { name: "keyboard"; size: 22; anchors.verticalCenter: parent.verticalCenter }
    HudSeparator { vertical: true; anchors.verticalCenter: parent.verticalCenter }
    HudIcon {
        name: root.networkUp ? "wifi" : "wifi-off"
        size: 22
        anchors.verticalCenter: parent.verticalCenter
    }
    HudIcon {
        visible: root.bluetoothOn
        name: "bluetooth"
        size: 22
        anchors.verticalCenter: parent.verticalCenter
    }
    HudIcon {
        visible: root.showVolume
        name: root.muted ? "volume-mute" : "volume"
        size: 22
        anchors.verticalCenter: parent.verticalCenter
    }
    Row {
        visible: root.hasBattery
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter
        HudIcon {
            name: root.charging ? "battery-charging" : "battery"
            size: 22
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: root.batteryPercent + "%"
            color: Theme.accent
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    HudSeparator { visible: root.showClock; vertical: true; anchors.verticalCenter: parent.verticalCenter }
    Text {
        visible: root.showClock
        text: (root.showDate ? Qt.formatDate(root.now, "ddd, MMM d") + "  " : "") + Qt.formatTime(root.now, "h:mm AP")
        color: Theme.accent
        font.family: Theme.uiFont
        font.pixelSize: Theme.fontNormal + 2
        anchors.verticalCenter: parent.verticalCenter
    }
}
