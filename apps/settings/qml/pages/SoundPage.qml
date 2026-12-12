import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property var sinks: []
    property var sources: []
    property int inVol: 0
    property bool inMuted: false

    // `wpctl status` lists "Sinks:" / "Sources:" with lines like " │  *   47. Built-in Audio Analog Stereo [vol: 0.50]"
    function parseStatus(text) {
        const res = { sinks: [], sources: [] }
        let sect = ""
        for (const raw of text.split("\n")) {
            const line = raw.replace(/[│├└─]/g, " ")
            if (/^\s*Sinks:/.test(line)) { sect = "sinks"; continue }
            if (/^\s*Sources:/.test(line)) { sect = "sources"; continue }
            if (/^\s*(Sink endpoints|Source endpoints|Streams|Filters|Clients|Devices|Video|Settings):/.test(line)) { sect = ""; continue }
            if (sect === "") continue
            const m = line.match(/^\s*(\*)?\s*(\d+)\.\s+(.*?)(\s+\[vol:.*)?$/)
            if (m) res[sect].push({ id: m[2], name: m[3], def: m[1] === "*" })
        }
        return res
    }
    function refresh() {
        SystemStatus.refresh()
        if (SystemInfo.hasProgram("wpctl")) { st.run("wpctl", ["status"]); inv.run("wpctl", ["get-volume", "@DEFAULT_AUDIO_SOURCE@"]) }
    }
    Component.onCompleted: refresh()
    Proc { id: st; onFinished: (c, out) => { const r = page.parseStatus(out); page.sinks = r.sinks; page.sources = r.sources } }
    Proc { id: inv; onFinished: (c, out) => { const m = out.match(/Volume:\s*([0-9.]+)/); page.inVol = m ? Math.round(parseFloat(m[1]) * 100) : 0; page.inMuted = out.indexOf("[MUTED]") >= 0 } }
    Proc { id: act; onFinished: page.refresh() }

    Text { text: "Sound"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    SettingRow {
        title: "Output volume"
        description: "Uses PipeWire (wpctl)."
        Row {
            spacing: 12
            HudSlider { width: 220; from: 0; to: 100; stepSize: 1; value: SystemStatus.volume; onMoved: SystemStatus.setVolume(Math.round(value)) }
            Text { width: 44; text: SystemStatus.muted ? "muted" : SystemStatus.volume + "%"; color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal }
        }
    }
    SettingRow { title: "Mute output"; HudSwitch { checked: SystemStatus.muted; onToggled: SystemStatus.toggleMute() } }

    SettingRow {
        title: "Output device"
        description: page.sinks.length === 0 ? "No output device found." : "Where sound plays."
        HudComboBox {
            width: 280; visible: page.sinks.length > 0
            model: page.sinks.map(s => ({ text: s.name, value: s.id }))
            currentIndex: Math.max(0, page.sinks.findIndex(s => s.def))
            onActivated: (i) => { currentIndex = i; act.run("wpctl", ["set-default", model[i].value]) }
        }
    }
    SettingRow {
        title: "Input device"
        description: page.sources.length === 0 ? "No microphone found." : "Microphone used by apps."
        HudComboBox {
            width: 280; visible: page.sources.length > 0
            model: page.sources.map(s => ({ text: s.name, value: s.id }))
            currentIndex: Math.max(0, page.sources.findIndex(s => s.def))
            onActivated: (i) => { currentIndex = i; act.run("wpctl", ["set-default", model[i].value]) }
        }
    }
    SettingRow {
        title: "Microphone volume"
        visible: page.sources.length > 0
        Row {
            spacing: 12
            HudSlider { width: 220; from: 0; to: 100; stepSize: 1; value: page.inVol; onMoved: act.run("wpctl", ["set-volume", "@DEFAULT_AUDIO_SOURCE@", Math.round(value) + "%"]) }
            Text { width: 44; text: page.inMuted ? "muted" : page.inVol + "%"; color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal }
        }
    }
    SettingRow {
        title: "Mute microphone"
        visible: page.sources.length > 0
        HudSwitch { checked: page.inMuted; onToggled: act.run("wpctl", ["set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]) }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "An equalizer / sound tuning is not available yet."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
}
