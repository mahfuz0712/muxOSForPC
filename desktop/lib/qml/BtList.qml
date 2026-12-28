import QtQuick
import QtQuick.Layouts
import Mux

// Compact Bluetooth device list (used by Quick Settings): tap a device to connect / disconnect,
// unpaired devices are paired (no-PIN pairing only). Uses BlueZ through bluetoothctl.
ColumnLayout {
    id: root
    spacing: 4
    property bool expanded: false
    property bool headerVisible: true   // false when a tile chevron drives `expanded`
    property var devices: []
    property var pairedSet: ({})
    property var connectedSet: ({})
    property bool scanning: false
    property string message: ""

    function parse(out) {
        const s = {}
        for (const line of out.split("\n")) { const m = line.match(/^Device ([0-9A-F:]{17})/i); if (m) s[m[1]] = true }
        return s
    }
    function refresh() {
        if (!SystemInfo.hasProgram("bluetoothctl")) { message = "BlueZ (bluetoothctl) is not installed."; return }
        all.run("bluetoothctl", ["devices"])
    }
    // Discovery runs inside this process (BlueZ D-Bus) for as long as the list is open; the laptop is visible to phones meanwhile.
    onExpandedChanged: {
        scanning = expanded
        QuickSettings.setBluetoothScanning(expanded)
        QuickSettings.setBluetoothVisible(expanded)
        if (expanded) refresh()
    }
    Component.onDestruction: { QuickSettings.setBluetoothScanning(false); QuickSettings.setBluetoothVisible(false) }
    Timer { interval: 2500; repeat: true; running: root.expanded; onTriggered: root.refresh() }

    Proc { id: all; onFinished: (c, out) => {
        const l = []
        for (const line of out.split("\n")) { const m = line.match(/^Device ([0-9A-F:]{17}) (.*)$/i); if (m) l.push({ mac: m[1], name: m[2] }) }
        root.devices = l
        paired.run("bluetoothctl", ["devices", "Paired"]) } }
    Proc { id: paired; onFinished: (c, out) => { root.pairedSet = root.parse(out); conn.run("bluetoothctl", ["devices", "Connected"]) } }
    Proc { id: conn; onFinished: (c, out) => { root.connectedSet = root.parse(out) } }
    Proc { id: act; onFinished: (code, out, err) => {
        const t = (out + err).trim().split("\n").pop()
        root.message = code === 0 ? "Done." : (t || "Failed")
        root.refresh() } }

    Rectangle {
        visible: root.headerVisible
        Layout.fillWidth: true
        implicitHeight: 40
        color: hdr.containsMouse ? Theme.hoverFill : "transparent"
        border.color: Theme.accentDim
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
            HudIcon { name: "bluetooth"; size: 20 }
            Text {
                Layout.fillWidth: true
                text: "Bluetooth devices"
                elide: Text.ElideRight
                color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
            }
            Text { visible: root.scanning; text: "scanning…"; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
            Text { text: root.expanded ? "▴" : "▾"; color: Theme.accent; font.pixelSize: Theme.fontNormal }
        }
        MouseArea { id: hdr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.expanded = !root.expanded }
    }

    Repeater {
        model: root.expanded ? root.devices.slice(0, 7) : []
        delegate: Rectangle {
            required property var modelData
            readonly property bool isPaired: root.pairedSet[modelData.mac] === true
            readonly property bool isConn: root.connectedSet[modelData.mac] === true
            Layout.fillWidth: true
            implicitHeight: 38
            color: isConn ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
            border.color: isConn ? Theme.accent : Theme.accentDim
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall + 1 }
                Text { text: isConn ? "connected" : (isPaired ? "paired" : "pair"); color: isConn ? Theme.success : Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true
                onClicked: {
                    root.message = "Working…"
                    if (isConn) act.run("bluetoothctl", ["disconnect", modelData.mac])
                    else if (isPaired) act.run("bluetoothctl", ["connect", modelData.mac])
                    else act.run("sh", ["-c", "bluetoothctl trust \"$1\" >/dev/null; bluetoothctl pair \"$1\" && bluetoothctl connect \"$1\"", "sh", modelData.mac])
                }
            }
        }
    }
    Text {
        visible: root.expanded && root.devices.length === 0
        text: root.scanning ? "Searching…" : "No devices found."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }
    Text { visible: root.expanded && root.message !== ""; Layout.fillWidth: true; text: root.message; wrapMode: Text.WordWrap; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
}
