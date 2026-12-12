import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    function get(key, def) { return Config.value("input", key, def) }
    function set(key, v) { Config.setValue("input", key, v) }
    property int rev: 0

    Text { text: "Mouse & Touchpad"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    SettingRow {
        title: "Pointer speed"
        description: "Stored in ~/.config/mux/mux.conf."
        HudSlider { width: 220; from: -100; to: 100; stepSize: 5; value: page.get("pointerSpeed", 0) * 100; onMoved: page.set("pointerSpeed", Math.round(value) / 100) }
    }
    SettingRow {
        title: "Natural scrolling"
        description: "Content follows your fingers."
        HudSwitch { checked: { page.rev; return page.get("naturalScroll", false) === true || page.get("naturalScroll", false) === "true" }
                    onToggled: { page.set("naturalScroll", !checked); page.rev++ } }
    }
    SettingRow {
        title: "Tap to click"
        HudSwitch { checked: { page.rev; return page.get("tapToClick", true) === true || page.get("tapToClick", true) === "true" }
                    onToggled: { page.set("tapToClick", !checked); page.rev++ } }
    }
    SettingRow {
        title: "Left-handed mouse"
        description: "Swap the left and right buttons."
        HudSwitch { checked: { page.rev; return page.get("leftHanded", false) === true || page.get("leftHanded", false) === "true" }
                    onToggled: { page.set("leftHanded", !checked); page.rev++ } }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "These choices are saved, but the muxOS compositor does not apply them to the input devices yet. Qt's Wayland compositor has no built-in libinput settings, so applying them needs compositor work that is still open. Pointers and touchpads currently use libinput defaults."
        color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
}
