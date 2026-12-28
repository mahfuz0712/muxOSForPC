import QtQuick
import QtQuick.Layouts
import Mux

// Quick Settings drop-down under the top panel. All hardware access goes through the
// QuickSettings / SystemStatus C++ singletons; this file is presentation only.
Item {
    id: root

    signal closeRequested()
    signal powerRequested()

    anchors.fill: parent
    focus: visible

    onVisibleChanged: if (visible) {
        SystemStatus.refresh()
        QuickSettings.refresh()
        box.forceActiveFocus()
    }

    // Escape closes regardless of which child currently holds the active focus
    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: root.closeRequested()
    }

    // Click outside closes (the top panel itself stays clickable: this layer starts below it).
    MouseArea {
        x: 0
        y: Theme.panelHeight
        width: parent.width
        height: parent.height - Theme.panelHeight
        onClicked: root.closeRequested()
    }

    FocusScope {
        id: box
        readonly property real maxW: 440
        width: Math.min(maxW, root.width - 16)
        height: Math.min(content.implicitHeight + 24, root.height - Theme.panelHeight - 16)
        x: root.width - width - 10
        y: Theme.panelHeight + 4
        Keys.onEscapePressed: root.closeRequested()

        HudFrame {
            anchors.fill: parent
            cut: 14
            fillColor: Theme.panelFill
            MouseArea { anchors.fill: parent }   // swallow clicks inside the panel
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: 12
            contentWidth: width
            contentHeight: content.implicitHeight
            clip: true
            interactive: contentHeight > height

            ColumnLayout {
                id: content
                width: parent.width
                spacing: 10

                // ---- header ---------------------------------------------------------------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Rectangle {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        radius: 24
                        color: Theme.accentSoft
                        border.color: Theme.accent
                        HudIcon { anchors.centerIn: parent; name: "user"; size: 28 }
                    }
                    Column {
                        Layout.fillWidth: true
                        Text { text: SystemInfo.userName; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
                        Text { text: SystemInfo.userName + "@" + SystemInfo.hostname; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
                        Text {
                            visible: SystemStatus.hasBattery
                            text: "Battery " + SystemStatus.batteryPercent + "%" + (SystemStatus.charging ? " · charging" : "")
                            color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
                        }
                    }
                    Item {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        activeFocusOnTab: true
                        Keys.onReturnPressed: root.powerRequested()
                        Keys.onSpacePressed: root.powerRequested()
                        Accessible.role: Accessible.Button
                        Accessible.name: "Power"
                        HudIcon { anchors.centerIn: parent; name: "power"; size: 28 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.powerRequested() }
                    }
                }
                HudSeparator { Layout.fillWidth: true }

                // ---- tiles ----------------------------------------------------------------------
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10
                    readonly property real tileW: (width - columnSpacing) / 2

                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        icon: QuickSettings.wifiEnabled ? "wifi" : "wifi-off"
                        label: "Wi-Fi"
                        stateText: QuickSettings.wifiStatus
                        active: QuickSettings.wifiEnabled
                        available: QuickSettings.wifiAvailable
                        onClicked: QuickSettings.setWifiEnabled(!QuickSettings.wifiEnabled)
                    }
                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        icon: QuickSettings.bluetoothEnabled ? "bluetooth" : "bluetooth-off"
                        label: "Bluetooth"
                        stateText: QuickSettings.bluetoothEnabled ? "On" : "Off"
                        active: QuickSettings.bluetoothEnabled
                        available: QuickSettings.bluetoothAvailable
                        onClicked: QuickSettings.setBluetoothEnabled(!QuickSettings.bluetoothEnabled)
                    }
                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        icon: "plane"
                        label: "Airplane Mode"
                        stateText: QuickSettings.airplane ? "On" : "Off"
                        active: QuickSettings.airplane
                        available: QuickSettings.airplaneAvailable
                        onClicked: QuickSettings.setAirplane(!QuickSettings.airplane)
                    }
                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        icon: "bell-off"
                        label: "Do Not Disturb"
                        stateText: QuickSettings.doNotDisturb ? "On" : "Off"
                        active: QuickSettings.doNotDisturb
                        onClicked: QuickSettings.doNotDisturb = !QuickSettings.doNotDisturb
                    }
                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        visible: QuickSettings.autoRotateAvailable   // only on devices with an accelerometer
                        icon: "rotate"
                        label: "Auto-Rotate"
                        stateText: "Not supported yet"
                        available: false
                    }
                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        icon: "leaf"
                        label: "Battery Saver"
                        stateText: QuickSettings.powerSaver ? "On" : "Off"
                        active: QuickSettings.powerSaver
                        available: QuickSettings.powerSaverAvailable
                        onClicked: QuickSettings.setPowerSaver(!QuickSettings.powerSaver)
                    }
                    QuickTile {
                        Layout.preferredWidth: parent.tileW
                        icon: "sun"
                        label: "Night Light"
                        stateText: QuickSettings.nightLight ? "On" : "Off"
                        active: QuickSettings.nightLight
                        onClicked: QuickSettings.nightLight = !QuickSettings.nightLight
                    }
                }
                WifiList {
                    Layout.fillWidth: true
                    visible: QuickSettings.wifiAvailable && QuickSettings.wifiEnabled
                }
                BtList {
                    Layout.fillWidth: true
                    visible: QuickSettings.bluetoothAvailable && QuickSettings.bluetoothEnabled
                }
                HudSeparator { Layout.fillWidth: true }

                // ---- sliders --------------------------------------------------------------------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    opacity: QuickSettings.brightnessAvailable ? 1 : 0.45
                    HudIcon { name: "sun"; size: 24 }
                    HudSlider {
                        id: bright
                        Layout.fillWidth: true
                        from: 1; to: 100; stepSize: 1
                        enabled: QuickSettings.brightnessAvailable
                        activeFocusOnTab: true
                        value: QuickSettings.brightness
                        onMoved: QuickSettings.setBrightness(Math.round(value))
                        Accessible.name: "Brightness"
                    }
                    Text {
                        Layout.preferredWidth: 56
                        horizontalAlignment: Text.AlignRight
                        text: QuickSettings.brightnessAvailable ? Math.round(bright.value) + "%" : "n/a"
                        color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    readonly property bool ok: SystemStatus.volume >= 0
                    opacity: ok ? 1 : 0.45
                    HudIcon {
                        name: SystemStatus.muted ? "volume-mute" : "volume"
                        size: 24
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SystemStatus.toggleMute() }
                    }
                    HudSlider {
                        id: vol
                        Layout.fillWidth: true
                        from: 0; to: 100; stepSize: 1
                        enabled: parent.ok
                        activeFocusOnTab: true
                        value: Math.max(0, SystemStatus.volume)
                        onMoved: SystemStatus.setVolume(Math.round(value))
                        Accessible.name: "Volume"
                    }
                    Text {
                        Layout.preferredWidth: 56
                        horizontalAlignment: Text.AlignRight
                        text: parent.ok ? Math.round(vol.value) + "%" : "n/a"
                        color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall
                    }
                }
                HudSeparator { Layout.fillWidth: true }

                // ---- footer links ---------------------------------------------------------------
                Repeater {
                    model: [
                        { icon: "settings", text: "Settings", page: "appearance" },
                        { icon: "info", text: "About MUXOS", page: "about" }
                    ]
                    delegate: Item {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 38
                        activeFocusOnTab: true
                        function go() { ProcessLauncher.openSettings(modelData.page); root.closeRequested() }
                        Keys.onReturnPressed: go()
                        Keys.onSpacePressed: go()
                        Rectangle {
                            anchors.fill: parent
                            color: ma.containsMouse || parent.activeFocus ? Theme.hoverFill : "transparent"
                        }
                        HudIcon { id: li; name: modelData.icon; size: 22; x: 8; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.left: li.right; anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.text
                            color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
                        }
                        HudIcon { name: "chevron-right"; size: 20; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: parent.go() }
                    }
                }
            }
        }
    }
}
