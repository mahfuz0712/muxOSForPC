import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property string message: ""
    Component.onCompleted: QuickSettings.refresh()
    Text { text: "Power & Lock"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }

    SettingRow {
        title: "Battery"
        visible: SystemStatus.hasBattery
        Text {
            text: SystemStatus.batteryPercent + "%" + (SystemStatus.charging ? "  (charging)" : "")
            color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
        }
    }

    Text { text: "Power mode"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 6 }
    Text {
        visible: !QuickSettings.powerSaverAvailable
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Unavailable: the power-profiles-daemon service is not running, so the power mode cannot be changed."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }
    Repeater {
        model: QuickSettings.powerSaverAvailable ? [
            { id: "performance", name: "Performance", text: "Fastest. Uses more power and runs warmer." },
            { id: "balanced", name: "Balanced", text: "Good speed and battery life for everyday use." },
            { id: "power-saver", name: "Power saving", text: "Longest battery life; the computer may feel slower." } ] : []
        delegate: Rectangle {
            required property var modelData
            readonly property bool sel: QuickSettings.powerProfile === modelData.id
            Layout.fillWidth: true
            implicitHeight: 58
            color: sel ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
            border.color: sel ? Theme.accent : Theme.accentDim
            Column {
                anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 14
                Text { text: modelData.name; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; font.bold: sel }
                Text { text: modelData.text; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true
                onClicked: page.message = QuickSettings.setPowerProfile(modelData.id) ? "" : "This computer does not offer the " + modelData.name + " mode."
            }
        }
    }
    Text { visible: page.message !== ""; text: page.message; color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }

    SettingRow {
        title: "Lock screen after inactivity"
        description: "0 disables automatic locking."
        HudComboBox {
            width: 180
            model: [0, 1, 2, 5, 10, 15, 30, 60].map(m => ({ text: m === 0 ? "Never" : m + " min", value: m }))
            currentIndex: Math.max(0, [0, 1, 2, 5, 10, 15, 30, 60].indexOf(Config.lockTimeoutMinutes))
            onActivated: (i) => Config.lockTimeoutMinutes = model[i].value
        }
    }
    HudButton { text: "Lock now"; iconName: "lock"; onClicked: SessionActions.lock() }
}
