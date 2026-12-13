import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    spacing: 8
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
    // ---- screen: resolution, refresh rate, scale (applied at the next sign-in) ---------------------
    property var modes: []
    Proc {
        id: modeProbe
        onFinished: (code, out, err) => {
            const seen = {}, list = []
            out.split("\n").forEach(l => { l = l.trim(); if (/^\d+x\d+$/.test(l) && !seen[l]) { seen[l] = true; list.push(l) } })
            modes = list
        }
    }
    Component.onCompleted: { QuickSettings.refresh(); modeProbe.run("sh", ["-c",
        "for d in /sys/class/drm/card*-*; do [ \"$(cat $d/status 2>/dev/null)\" = connected ] && cat $d/modes; done"]) }

    Text { Layout.topMargin: 10; text: "Screen"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2 }
    SettingRow {
        title: "Resolution"
        description: modes.length > 0 ? "Modes reported by your display." : "No display modes could be read."
        HudComboBox {
            width: 200
            enabled: modes.length > 0
            model: [{ text: "Automatic (preferred)", value: "" }].concat(modes.map(m => ({ text: m, value: m })))
            currentIndex: Math.max(0, model.findIndex(e => e.value === Config.value("display", "mode", "")))
            onActivated: (i) => Config.setValue("display", "mode", model[i].value)
        }
    }
    SettingRow {
        title: "Refresh rate"
        description: "Used when the display supports it; otherwise the display's own rate is kept."
        HudComboBox {
            width: 200
            model: [{ text: "Automatic", value: "" }, { text: "30 Hz", value: "30" }, { text: "50 Hz", value: "50" },
                    { text: "60 Hz", value: "60" }, { text: "75 Hz", value: "75" }, { text: "90 Hz", value: "90" },
                    { text: "120 Hz", value: "120" }, { text: "144 Hz", value: "144" }]
            currentIndex: Math.max(0, model.findIndex(e => e.value === Config.value("display", "refresh", "")))
            onActivated: (i) => Config.setValue("display", "refresh", model[i].value)
        }
    }
    SettingRow {
        title: "Scale"
        description: "Makes everything bigger on high-resolution screens."
        HudComboBox {
            width: 200
            model: [{ text: "100%", value: "1" }, { text: "125%", value: "1.25" }, { text: "150%", value: "1.5" },
                    { text: "175%", value: "1.75" }, { text: "200%", value: "2" }]
            currentIndex: Math.max(0, model.findIndex(e => e.value === String(Config.value("display", "scale", "1"))))
            onActivated: (i) => Config.setValue("display", "scale", model[i].value)
        }
    }
    RowLayout {
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: "Resolution, refresh rate and scale are applied the next time you sign in."
            color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
        }
        HudButton { text: "Sign out now"; iconName: "power"; onClicked: SessionActions.logout() }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Colour calibration / ICC profiles are not available: the compositor has no colour management yet."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
}
