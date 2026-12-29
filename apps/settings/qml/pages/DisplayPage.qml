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
    // ---- monitors (wlr-randr): resolution, refresh rate, scale, position, on/off; reverts unless confirmed ----
    id: page
    property var monitors: []          // parsed from `wlr-randr`
    property var edits: ({})           // name -> { enabled, mode: "WxH", hz: "60.00", scale, place: "right-of:NAME"|"" }
    property var snapshot: []          // state before the last Apply, for Revert
    property int countdown: 0
    property string message: ""

    function parse(text) {
        const out = []
        let cur = null, inModes = false
        for (const raw of text.split("\n")) {
            if (raw.length === 0) continue
            if (raw[0] !== " ") {
                cur = { name: raw.split(" ")[0], desc: raw.indexOf('"') >= 0 ? raw.split('"')[1] : "", enabled: true, modes: [], x: 0, y: 0, scale: 1 }
                out.push(cur); inModes = false; continue
            }
            if (!cur) continue
            const l = raw.trim()
            if (l.startsWith("Enabled:")) cur.enabled = l.indexOf("yes") >= 0
            else if (l.startsWith("Modes:")) inModes = true
            else if (l.startsWith("Position:")) { const m = l.match(/(-?\d+),(-?\d+)/); if (m) { cur.x = +m[1]; cur.y = +m[2] } }
            else if (l.startsWith("Scale:")) cur.scale = parseFloat(l.split(":")[1])
            else if (inModes) {
                const m = l.match(/^(\d+)x(\d+) px, ([\d.]+) Hz(.*)$/)
                if (m) cur.modes.push({ w: +m[1], h: +m[2], hz: parseFloat(m[3]), current: m[4].indexOf("current") >= 0, preferred: m[4].indexOf("preferred") >= 0 })
                else if (!/^\d/.test(l)) inModes = false
            }
        }
        return out
    }
    function current(m) { return m.modes.find(x => x.current) || m.modes.find(x => x.preferred) || m.modes[0] }
    function resolutions(m) {
        const seen = {}, list = []
        m.modes.slice().sort((a, b) => b.w * b.h - a.w * a.h).forEach(x => { const k = x.w + "x" + x.h; if (!seen[k]) { seen[k] = 1; list.push(k) } })
        return list
    }
    function rates(m, res) { return m.modes.filter(x => (x.w + "x" + x.h) === res).map(x => x.hz).sort((a, b) => b - a) }

    function argsFor(list) {            // list: [{name, enabled, w, h, hz, scale, x, y}]
        const a = []
        for (const o of list) {
            a.push("--output", o.name)
            if (!o.enabled) { a.push("--off"); continue }
            a.push("--on", "--mode", o.w + "x" + o.h + "@" + o.hz.toFixed(3) + "Hz", "--scale", String(o.scale), "--pos", o.x + "," + o.y)
        }
        return a
    }
    function stateOf(m) { const c = current(m); return { name: m.name, enabled: m.enabled, w: c ? c.w : 0, h: c ? c.h : 0, hz: c ? c.hz : 60, scale: m.scale, x: m.x, y: m.y } }

    function reload() { probe.run("wlr-randr", []) }
    Proc { id: probe; onFinished: (code, out) => { if (code === 0) page.monitors = page.parse(out); else page.message = "wlr-randr is not available, so monitors cannot be configured here." } }
    Proc { id: apply; onFinished: (code, out, err) => { if (code !== 0) page.message = "Could not apply: " + err; page.reload() } }
    Timer { id: tick; interval: 1000; repeat: true; onTriggered: { page.countdown--; if (page.countdown <= 0) { tick.stop(); page.revert() } } }
    Component.onCompleted: { QuickSettings.refresh(); reload() }

    function applyEdits() {
        snapshot = monitors.map(stateOf)
        const list = []
        let x = 0
        const ordered = monitors.slice()
        for (const m of ordered) {
            const e = edits[m.name] || {}
            const c = current(m)
            const res = e.mode || (c ? c.w + "x" + c.h : "")
            const parts = res.split("x")
            const rl = rates(m, res)
            const hz = e.hz ? parseFloat(e.hz) : (c && (c.w + "x" + c.h) === res ? c.hz : (rl[0] || 60))
            list.push({ name: m.name, enabled: e.enabled === undefined ? m.enabled : e.enabled, w: +parts[0], h: +parts[1], hz: hz,
                        scale: e.scale ? parseFloat(e.scale) : m.scale, x: 0, y: 0 })
        }
        // side by side, left to right in the order listed (the first one is the left-most)
        for (const o of list) { if (!o.enabled) continue; o.x = x; x += Math.round(o.w / o.scale) }
        apply.run("wlr-randr", argsFor(list))
        countdown = 15
        tick.restart()
        pendingList = list
    }
    property var pendingList: []
    function keep() {
        tick.stop(); countdown = 0
        Config.setValue("display", "randr", argsFor(pendingList).join(" "))
        ProcessLauncher.launchProgram("mux-wayfire-conf")
        message = "Display settings saved."
        edits = ({})
    }
    function revert() { tick.stop(); countdown = 0; apply.run("wlr-randr", argsFor(snapshot)); message = "Reverted to the previous display settings." }

    Text { Layout.topMargin: 10; text: "Monitors"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2 }
    Text {
        visible: monitors.length > 1
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Monitors are placed side by side in the order listed below. The first one is on the left."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
    Repeater {
        model: page.monitors
        delegate: ColumnLayout {
            id: card
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 6
            readonly property var cur: page.current(modelData)
            readonly property string selRes: (page.edits[modelData.name] && page.edits[modelData.name].mode) || (cur ? cur.w + "x" + cur.h : "")
            function setEdit(k, v) { const e = Object.assign({}, page.edits[modelData.name] || {}); e[k] = v; if (k === "mode") delete e.hz; const all = Object.assign({}, page.edits); all[modelData.name] = e; page.edits = all }

            SettingRow {
                title: modelData.name + (modelData.desc ? "  " + modelData.desc : "")
                description: modelData.enabled ? (cur ? cur.w + "x" + cur.h + " at " + cur.hz.toFixed(0) + " Hz" : "") : "Off"
                HudSwitch {
                    enabled: page.monitors.length > 1 || !modelData.enabled
                    checked: page.edits[modelData.name] && page.edits[modelData.name].enabled !== undefined ? page.edits[modelData.name].enabled : modelData.enabled
                    onToggled: card.setEdit("enabled", checked)
                }
            }
            SettingRow {
                title: "Resolution"
                HudComboBox {
                    width: 200
                    model: page.resolutions(modelData).map(r => ({ text: r, value: r }))
                    currentIndex: Math.max(0, model.findIndex(e => e.value === card.selRes))
                    onActivated: (i) => card.setEdit("mode", model[i].value)
                }
            }
            SettingRow {
                title: "Refresh rate"
                HudComboBox {
                    width: 200
                    model: page.rates(modelData, card.selRes).map(r => ({ text: r.toFixed(0) + " Hz", value: r.toFixed(3) }))
                    currentIndex: { const c = card.cur; const want = (page.edits[modelData.name] && page.edits[modelData.name].hz) || (c ? c.hz.toFixed(3) : ""); return Math.max(0, model.findIndex(e => e.value === want)) }
                    onActivated: (i) => card.setEdit("hz", model[i].value)
                }
            }
            SettingRow {
                title: "Scale"
                HudComboBox {
                    width: 200
                    model: [{ text: "100%", value: "1" }, { text: "125%", value: "1.25" }, { text: "150%", value: "1.5" }, { text: "175%", value: "1.75" }, { text: "200%", value: "2" }]
                    currentIndex: { const want = String((page.edits[modelData.name] && page.edits[modelData.name].scale) || modelData.scale); return Math.max(0, model.findIndex(e => parseFloat(e.value) === parseFloat(want))) }
                    onActivated: (i) => card.setEdit("scale", model[i].value)
                }
            }
        }
    }
    Text { visible: monitors.length === 0 && message === ""; text: "Looking for monitors..."; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
    RowLayout {
        visible: monitors.length > 0 && countdown === 0
        HudButton { text: "Apply"; iconName: "check"; primary: true; onClicked: page.applyEdits() }
        HudButton { text: "Detect again"; iconName: "refresh"; onClicked: page.reload() }
    }
    Rectangle {
        visible: countdown > 0
        Layout.fillWidth: true
        implicitHeight: 64
        color: Theme.accentSoft
        border.color: Theme.accent
        RowLayout {
            anchors.fill: parent; anchors.margins: 12; spacing: 12
            Text { Layout.fillWidth: true; text: "Keep these display settings? Reverting in " + countdown + " s"; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
            HudButton { text: "Keep"; primary: true; onClicked: page.keep() }
            HudButton { text: "Revert"; onClicked: page.revert() }
        }
    }
    Text { visible: message !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: message; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Colour calibration / ICC profiles are not available: the compositor has no colour management yet."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
}
