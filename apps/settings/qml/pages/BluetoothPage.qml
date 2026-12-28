import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property var devices: []
    property string message: ""
    property bool scanning: false

    function refresh() {
        if (!SystemInfo.hasProgram("bluetoothctl")) { message = "BlueZ (bluetoothctl) is not installed."; return }
        all.run("bluetoothctl", ["devices"])
    }
    Component.onCompleted: { QuickSettings.refresh(); refresh(); applyDiscovery() }
    Component.onDestruction: { QuickSettings.setBluetoothScanning(false); QuickSettings.setBluetoothVisible(false) }
    // While this page is open and Bluetooth is on: scan for devices and be visible to other devices.
    function applyDiscovery() {
        const on = QuickSettings.bluetoothEnabled
        QuickSettings.setBluetoothScanning(on)
        QuickSettings.setBluetoothVisible(on)
        scanning = on
    }
    Connections { target: QuickSettings; function onChanged() { if (QuickSettings.bluetoothEnabled !== page.scanning) page.applyDiscovery() } }
    Timer { interval: 2500; repeat: true; running: QuickSettings.bluetoothEnabled; onTriggered: page.refresh() }

    property var pairedSet: ({})
    property var connectedSet: ({})
    Proc { id: all; onFinished: (c, out) => {
        const l = []
        for (const line of out.split("\n")) { const m = line.match(/^Device ([0-9A-F:]{17}) (.*)$/i); if (m) l.push({ mac: m[1], name: m[2] }) }
        page.devices = l
        paired.run("bluetoothctl", ["devices", "Paired"]) } }
    Proc { id: paired; onFinished: (c, out) => {
        const s = {}; for (const line of out.split("\n")) { const m = line.match(/^Device ([0-9A-F:]{17})/i); if (m) s[m[1]] = true }
        page.pairedSet = s
        conn.run("bluetoothctl", ["devices", "Connected"]) } }
    Proc { id: conn; onFinished: (c, out) => {
        const s = {}; for (const line of out.split("\n")) { const m = line.match(/^Device ([0-9A-F:]{17})/i); if (m) s[m[1]] = true }
        page.connectedSet = s } }
    Proc { id: act; onFinished: (code, out, err) => {
        const t = (out + err).trim().split("\n").pop()
        page.message = code === 0 && /successful|Connection successful|Pairing successful|removed/i.test(out) ? t : (t || "Failed")
        page.refresh() } }

    Text { text: "Bluetooth"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    SettingRow {
        title: "Bluetooth"
        description: QuickSettings.bluetoothAvailable ? (QuickSettings.bluetoothEnabled ? "On" : "Off") : "No Bluetooth adapter found."
        HudSwitch {
            id: btSw
            enabled: QuickSettings.bluetoothAvailable
            checked: QuickSettings.bluetoothEnabled
            onToggled: { QuickSettings.setBluetoothEnabled(checked); refreshTimer.restart() }
            Connections { target: QuickSettings; function onChanged() { btSw.checked = QuickSettings.bluetoothEnabled } }
        }
    }
    Timer { id: refreshTimer; interval: 1500; onTriggered: page.refresh() }

    Text {
        visible: QuickSettings.bluetoothEnabled
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: (page.scanning ? "Searching for devices… " : "") + "This computer is visible to other devices as \"" + SystemInfo.hostname + "\" while this page is open."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }

    Repeater {
        model: QuickSettings.bluetoothEnabled ? page.devices : []
        delegate: Rectangle {
            required property var modelData
            readonly property bool isPaired: page.pairedSet[modelData.mac] === true
            readonly property bool isConn: page.connectedSet[modelData.mac] === true
            Layout.fillWidth: true
            implicitHeight: 56
            color: isConn ? Theme.accentSoft : "transparent"
            border.color: isConn ? Theme.accent : Theme.accentDim
            RowLayout {
                anchors.fill: parent; anchors.margins: 10; spacing: 10
                HudIcon { name: "bluetooth"; size: 20 }
                Column {
                    Layout.fillWidth: true
                    Text { text: modelData.name; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; elide: Text.ElideRight; width: parent.width }
                    Text { text: modelData.mac + (isConn ? "  ·  connected" : (isPaired ? "  ·  paired" : "")); color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
                }
                HudButton {
                    text: isConn ? "Disconnect" : (isPaired ? "Connect" : "Pair")
                    onClicked: {
                        page.message = "Working…"
                        if (isConn) act.run("bluetoothctl", ["disconnect", modelData.mac])
                        else if (isPaired) act.run("bluetoothctl", ["connect", modelData.mac])
                        else act.run("sh", ["-c", "bluetoothctl trust \"$1\" >/dev/null; bluetoothctl pair \"$1\" && bluetoothctl connect \"$1\"", "sh", modelData.mac])
                    }
                }
                HudButton { visible: isPaired; text: "Forget"; danger: true; onClicked: act.run("bluetoothctl", ["remove", modelData.mac]) }
            }
        }
    }
    Text { visible: page.message !== ""; Layout.fillWidth: true; text: page.message; wrapMode: Text.WordWrap; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Pairing works for devices that need no PIN confirmation (most headphones, mice, keyboards). Devices that ask for a PIN need the terminal tool bluetoothctl for now."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }

    Text { text: "Nearby Share"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 12 }
    SettingRow {
        title: "Nearby Share"
        description: "Unavailable. Debian has no Nearby Share / Quick Share service, so there is nothing to switch on yet."
        HudSwitch { enabled: false; checked: false }
    }
}
