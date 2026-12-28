import QtQuick
import QtQuick.Layouts
import Mux

// Compact Wi-Fi network picker (used by Quick Settings). Uses NetworkManager through nmcli.
ColumnLayout {
    id: root
    spacing: 4
    property bool expanded: false
    property bool headerVisible: true   // false when a tile chevron drives `expanded`
    property var aps: []
    property var saved: ({})
    property string pendingSsid: ""
    property string message: ""

    function splitT(line) {          // nmcli -t escapes ':' and '\' with a backslash
        const out = []; let cur = ""
        for (let i = 0; i < line.length; ++i) {
            const c = line[i]
            if (c === "\\" && i + 1 < line.length) cur += line[++i]
            else if (c === ":") { out.push(cur); cur = "" }
            else cur += c
        }
        out.push(cur)
        return out
    }
    function refresh() {
        listSaved.run("nmcli", ["-t", "-f", "NAME,TYPE", "connection", "show"])
        scan.run("nmcli", ["-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"])
    }
    onExpandedChanged: if (expanded) refresh()

    Proc { id: listSaved; onFinished: (c, out) => {
        const s = {}
        for (const l of out.split("\n")) { const f = root.splitT(l); if (f[1] === "802-11-wireless") s[f[0]] = true }
        root.saved = s } }
    Proc { id: scan; onFinished: (c, out) => {
        const seen = {}, list = []
        for (const l of out.split("\n")) {
            const f = root.splitT(l)
            if (f.length < 4 || f[1] === "" || seen[f[1]]) continue
            seen[f[1]] = true
            list.push({ ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", active: f[0] === "*" })
        }
        list.sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
        root.aps = list } }
    Proc { id: connect; onFinished: (code, out, err) => {
        root.message = code === 0 ? "Connected." : (err.trim() || out.trim() || "Could not connect.")
        root.pendingSsid = ""; pw.text = ""; QuickSettings.refresh(); root.refresh() } }

    // header: tap to show / hide the list
    Rectangle {
        visible: root.headerVisible
        Layout.fillWidth: true
        implicitHeight: 40
        color: hdr.containsMouse ? Theme.hoverFill : "transparent"
        border.color: Theme.accentDim
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
            HudIcon { name: "wifi"; size: 20 }
            Text {
                Layout.fillWidth: true
                text: QuickSettings.wifiSsid !== "" ? "Wi-Fi networks · " + QuickSettings.wifiSsid : "Wi-Fi networks"
                elide: Text.ElideRight
                color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
            }
            Text { text: root.expanded ? "▴" : "▾"; color: Theme.accent; font.pixelSize: Theme.fontNormal }
        }
        MouseArea { id: hdr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.expanded = !root.expanded }
    }

    Repeater {
        model: root.expanded ? root.aps.slice(0, 7) : []
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 38
            color: modelData.active ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
            border.color: modelData.active ? Theme.accent : Theme.accentDim
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                Text { Layout.fillWidth: true; text: modelData.ssid; elide: Text.ElideRight; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall + 1 }
                Text { visible: modelData.secure; text: "🔒"; font.pixelSize: Theme.fontSmall }
                Text { text: modelData.active ? "connected" : modelData.signal + "%"; color: modelData.active ? Theme.success : Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true
                onClicked: {
                    if (modelData.active) return
                    if (modelData.secure && root.saved[modelData.ssid] !== true) { root.pendingSsid = modelData.ssid; pw.forceActiveFocus() }
                    else { root.message = "Connecting to " + modelData.ssid + "…"; connect.run("nmcli", ["device", "wifi", "connect", modelData.ssid]) }
                }
            }
        }
    }
    Text {
        visible: root.expanded && root.aps.length === 0
        text: scan.running ? "Scanning…" : "No networks found."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
    RowLayout {
        visible: root.expanded && root.pendingSsid !== ""
        Layout.fillWidth: true
        HudTextField { id: pw; Layout.fillWidth: true; placeholderText: "Password for " + root.pendingSsid; echoMode: TextInput.Password; onAccepted: go.clicked() }
        HudButton { id: go; text: "Connect"; primary: true
            onClicked: { root.message = "Connecting…"; connect.run("nmcli", ["device", "wifi", "connect", root.pendingSsid, "password", pw.text]) } }
    }
    Text { visible: root.expanded && root.message !== ""; Layout.fillWidth: true; text: root.message; wrapMode: Text.WordWrap; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
}
