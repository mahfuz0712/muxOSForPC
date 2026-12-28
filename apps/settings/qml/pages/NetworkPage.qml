import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property var aps: []
    property var saved: ({})
    property var eth: []
    property string message: ""
    property string pendingSsid: ""
    property string selectedEth: ""
    property string mode: "all"        // "wifi" | "ethernet" | "all" (set by the Settings sidebar entry)
    readonly property bool showWifi: mode !== "ethernet"
    readonly property bool showEth: mode !== "wifi"

    // nmcli -t escapes ':' and '\' with a backslash
    function splitT(line) {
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
        if (!SystemInfo.hasProgram("nmcli")) { message = "NetworkManager (nmcli) is not installed."; return }
        listSaved.run("nmcli", ["-t", "-f", "NAME,TYPE", "connection", "show"])
        listEth.run("nmcli", ["-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"])
        if (QuickSettings.wifiEnabled) scan.run("nmcli", ["-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"])
    }
    Component.onCompleted: { QuickSettings.refresh(); refresh() }

    Proc { id: listSaved; onFinished: (c, out) => {
        const s = {}
        for (const l of out.split("\n")) { const f = page.splitT(l); if (f[1] === "802-11-wireless") s[f[0]] = true }
        page.saved = s } }
    Proc { id: scan; onFinished: (c, out, err) => {
        const seen = {}, list = []
        for (const l of out.split("\n")) {
            const f = page.splitT(l)
            if (f.length < 4 || f[1] === "" || seen[f[1]]) continue
            seen[f[1]] = true
            list.push({ ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", active: f[0] === "*" })
        }
        list.sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
        page.aps = list } }
    Proc { id: listEth; onFinished: (c, out) => {
        const l = []
        for (const line of out.split("\n")) { const f = page.splitT(line); if (f[1] === "ethernet") l.push({ dev: f[0], state: f[2], conn: f[3] }) }
        page.eth = l
        if (l.length > 0 && page.selectedEth === "") page.selectedEth = l[0].dev
        if (page.selectedEth !== "") ethInfo.run("nmcli", ["-t", "-f", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR", "device", "show", page.selectedEth]) } }
    property string ethDetail: ""
    Proc { id: ethInfo; onFinished: (c, out) => page.ethDetail = out.trim().split("\n").map(l => l.replace(/^([A-Z0-9.\[\]]+):/, "$1  ")).join("\n") }
    Proc { id: connect; onFinished: (code, out, err) => {
        page.message = code === 0 ? "Connected." : (err.trim() || out.trim() || "Could not connect.")
        page.pendingSsid = ""; pw.text = ""; page.refresh() } }
    Proc { id: ethcfg; onFinished: (code, out, err) => { page.message = code === 0 ? "Saved." : (err.trim() || "Could not save."); page.refresh() } }

    Text { text: mode === "wifi" ? "Wi-Fi" : (mode === "ethernet" ? "Ethernet" : "Network"); color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }

    // ---------------- Wi-Fi ----------------
    SettingRow {
        visible: page.showWifi
        title: "Wi-Fi"
        description: QuickSettings.wifiAvailable ? (QuickSettings.wifiEnabled ? (QuickSettings.wifiSsid !== "" ? "Connected to " + QuickSettings.wifiSsid : "Not connected") : "Off")
                                                 : "No Wi-Fi adapter found."
        HudSwitch {
            id: wifiSw
            enabled: QuickSettings.wifiAvailable
            checked: QuickSettings.wifiEnabled
            onToggled: { QuickSettings.setWifiEnabled(checked); refreshTimer.restart() }
            Connections { target: QuickSettings; function onChanged() { wifiSw.checked = QuickSettings.wifiEnabled } }
        }
    }
    Timer { id: refreshTimer; interval: 2500; onTriggered: page.refresh() }

    Repeater {
        model: (page.showWifi && QuickSettings.wifiEnabled) ? page.aps : []
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 48
            color: modelData.active ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
            border.color: modelData.active ? Theme.accent : Theme.accentDim
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                HudIcon { name: "wifi"; size: 20 }
                Text { Layout.fillWidth: true; text: modelData.ssid; elide: Text.ElideRight; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
                Text { text: modelData.secure ? "secured" : "open"; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
                Text { text: modelData.signal + "%"; color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
                Text { visible: page.saved[modelData.ssid] === true; text: "saved"; color: Theme.success; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true
                onClicked: {
                    if (modelData.active) return
                    if (modelData.secure && page.saved[modelData.ssid] !== true) { page.pendingSsid = modelData.ssid; pw.forceActiveFocus() }
                    else { page.message = "Connecting to " + modelData.ssid + "…"; connect.run("nmcli", ["device", "wifi", "connect", modelData.ssid]) }
                }
            }
        }
    }
    RowLayout {
        visible: page.showWifi && page.pendingSsid !== ""
        Layout.fillWidth: true
        HudTextField { id: pw; Layout.fillWidth: true; placeholderText: "Password for " + page.pendingSsid; echoMode: TextInput.Password; iconName: "lock"
            onAccepted: connectBtn.clicked() }
        HudButton { id: connectBtn; text: "Connect"; primary: true
            onClicked: { page.message = "Connecting…"; connect.run("nmcli", ["device", "wifi", "connect", page.pendingSsid, "password", pw.text]) } }
    }
    HudButton { visible: page.showWifi && QuickSettings.wifiAvailable && QuickSettings.wifiEnabled; text: "Scan again"; iconName: "refresh"; onClicked: page.refresh() }

    // ---------------- Ethernet ----------------
    Text { visible: page.mode === "all"; text: "Ethernet"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 12 }
    Text { visible: page.showEth && page.eth.length === 0; text: "No Ethernet adapter found."; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
    Repeater {
        model: page.showEth ? page.eth : []
        delegate: SettingRow {
            required property var modelData
            title: modelData.dev
            description: modelData.state + (modelData.conn !== "" ? "  ·  " + modelData.conn : "")
            HudButton {
                text: modelData.state.indexOf("connected") === 0 ? "Disconnect" : "Connect"
                onClicked: ethcfg.run("nmcli", ["device", modelData.state.indexOf("connected") === 0 ? "disconnect" : "connect", modelData.dev])
            }
        }
    }
    Text { visible: page.showEth && page.eth.length > 0 && page.ethDetail !== ""; Layout.fillWidth: true; text: page.ethDetail; color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall; wrapMode: Text.WrapAnywhere }

    ColumnLayout {
        visible: page.showEth && page.eth.length > 0
        Layout.fillWidth: true
        spacing: 6
        property bool manual: false
        id: ipbox
        SettingRow {
            title: "IPv4 configuration"
            description: "Automatic (DHCP) or a fixed address."
            HudComboBox { width: 200; model: ["Automatic (DHCP)", "Manual"]; currentIndex: ipbox.manual ? 1 : 0; onActivated: (i) => { currentIndex = i; ipbox.manual = i === 1 } }
        }
        ColumnLayout {
            visible: ipbox.manual; Layout.fillWidth: true; spacing: 6
            HudTextField { id: ipAddr; Layout.fillWidth: true; placeholderText: "Address with prefix, e.g. 192.168.1.50/24" }
            HudTextField { id: ipGw; Layout.fillWidth: true; placeholderText: "Gateway, e.g. 192.168.1.1" }
            HudTextField { id: ipDns; Layout.fillWidth: true; placeholderText: "DNS servers, comma separated, e.g. 1.1.1.1,8.8.8.8" }
        }
        HudButton {
            text: "Apply to " + page.selectedEth; primary: true
            onClicked: {
                const dev = page.selectedEth
                const name = "Wired " + dev
                const mods = ipbox.manual
                    ? ["ipv4.method", "manual", "ipv4.addresses", ipAddr.text, "ipv4.gateway", ipGw.text, "ipv4.dns", ipDns.text.replace(/\s/g, "")]
                    : ["ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", "", "ipv4.dns", ""]
                if (ipbox.manual && !/^\d+\.\d+\.\d+\.\d+\/\d+$/.test(ipAddr.text)) { page.message = "Enter the address as a.b.c.d/prefix."; return }
                page.message = "Applying…"
                ethcfg.run("sh", ["-c", "n=\"$1\"; d=\"$2\"; shift 2; nmcli connection show \"$n\" >/dev/null 2>&1 || nmcli connection add type ethernet ifname \"$d\" con-name \"$n\" >/dev/null; nmcli connection modify \"$n\" \"$@\" && nmcli connection up \"$n\"",
                             "sh", name, dev].concat(mods))
            }
        }
    }

    Text { visible: page.message !== ""; Layout.fillWidth: true; text: page.message; wrapMode: Text.WordWrap; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
}
