import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    spacing: 8
    Component.onCompleted: QuickSettings.refresh()
    Text { text: "Display"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    SettingRow {
        title: "Brightness"
        description: QuickSettings.brightnessAvailable ? "Built-in display backlight." : "Unavailable: no backlight found (desktop monitors cannot be dimmed from here)."
        Row {
            spacing: 12
            HudSlider {
                width: 220; enabled: QuickSettings.brightnessAvailable
                from: 1; to: 100; stepSize: 1
                value: QuickSettings.brightness
                onMoved: QuickSettings.setBrightness(Math.round(value))
            }
            Text { width: 44; text: QuickSettings.brightnessAvailable ? QuickSettings.brightness + "%" : "—"; color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal }
        }
    }
    SettingRow {
        title: "Night Light"
        description: "Warms the screen colors in the evening (a color overlay on the whole desktop)."
        HudSwitch { checked: QuickSettings.nightLight; onToggled: QuickSettings.nightLight = !checked }
    }
    SettingRow {
        title: "Auto-rotate"
        description: QuickSettings.autoRotateAvailable ? "An accelerometer was found, but rotating the screen is not implemented yet." : "Unavailable: no accelerometer found."
        HudSwitch { enabled: false; checked: false }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Resolution and refresh rate follow the monitor's preferred mode; choosing another mode is not available yet."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
}
