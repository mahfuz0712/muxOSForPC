import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    spacing: 8
    Text { text: "Power & Lock"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }

    SettingRow {
        title: "Battery"
        visible: SystemStatus.hasBattery
        Text {
            text: SystemStatus.batteryPercent + "%" + (SystemStatus.charging ? "  (charging)" : "")
            color: Theme.accent
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontNormal
        }
    }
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
    HudButton {
        text: "Lock now"
        iconName: "lock"
        onClicked: SessionActions.lock()
    }
}
