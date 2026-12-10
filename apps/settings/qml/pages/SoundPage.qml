import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    spacing: 8
    Component.onCompleted: SystemStatus.refresh()

    Text { text: "Sound"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    SettingRow {
        title: "Output volume"
        description: "Uses PipeWire (wpctl)."
        Row {
            spacing: 12
            HudSlider {
                width: 220
                from: 0; to: 100; stepSize: 1
                value: SystemStatus.volume
                onMoved: SystemStatus.setVolume(Math.round(value))
            }
            Text {
                width: 44
                text: SystemStatus.muted ? "muted" : SystemStatus.volume + "%"
                color: Theme.accent
                font.family: Theme.monoFont
                font.pixelSize: Theme.fontNormal
            }
        }
    }
    SettingRow {
        title: "Mute"
        HudSwitch { checked: SystemStatus.muted; onToggled: SystemStatus.toggleMute() }
    }
}
