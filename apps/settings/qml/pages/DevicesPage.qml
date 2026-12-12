import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property var devs: []
    property string usb: ""

    // Debian firmware/driver package that serves a device (vendor id + PCI class); "" when none is known.
    function recommend(d) {
        const v = d.vendor, c = d.cls
        const wifi = c === "0280", eth = c === "0200", gpu = c === "0300" || c === "0302", audio = c === "0403" || c === "0401"
        if (v === "8086" && wifi) return "firmware-iwlwifi"
        if (v === "10ec" && (wifi || eth)) return "firmware-realtek"
        if (v === "168c" && wifi) return "firmware-atheros"
        if (v === "14e4" && wifi) return "firmware-brcm80211"
        if (v === "14c3" && wifi) return "firmware-mediatek"
        if (v === "10de" && gpu) return "nvidia-driver"
        if (v === "1002" && gpu) return "firmware-amd-graphics"
        if (v === "8086" && gpu) return "firmware-intel-graphics"
        if (v === "8086" && audio) return "firmware-sof-signed"
        return ""
    }
    function parse(text) {
        const list = []; let cur = null
        for (const line of text.split("\n")) {
            const h = line.match(/^(\S+)\s+(.*?)\s+\[([0-9a-f]{4})\]:\s+(.*)\s+\[([0-9a-f]{4}):([0-9a-f]{4})\]/)
            if (h) {
                cur = { slot: h[1], kind: h[2], cls: h[3], name: h[4], vendor: h[5], driver: "", modules: "" }
                if (/^(02|03|04)/.test(cur.cls)) list.push(cur); else cur = null
                continue
            }
            if (!cur) continue
            const d = line.match(/Kernel driver in use:\s*(\S+)/); if (d) cur.driver = d[1]
            const m = line.match(/Kernel modules:\s*(.+)/); if (m) cur.modules = m[1]
        }
        return list
    }
    function refresh() {
        if (SystemInfo.hasProgram("lspci")) pci.run("lspci", ["-nnk"])
        else log.append("lspci is not installed (package pciutils).")
        if (SystemInfo.hasProgram("lsusb")) usbp.run("lsusb", [])
    }
    Component.onCompleted: refresh()
    Proc { id: pci; onFinished: (c, out) => page.devs = page.parse(out) }
    Proc { id: usbp; onFinished: (c, out) => page.usb = out.trim() }
    Proc {
        id: inst
        onLine: (l) => log.append(l)
        onFinished: (code, out, err) => { log.append(code === 0 ? "Finished." : (err.trim() || "Failed (exit code " + code + ").")); page.refresh() }
    }

    Text { text: "Devices & Drivers"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Network, graphics and audio devices found in this computer, and the driver the kernel is using for each. Drivers come from the Debian archive and need an internet connection."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }
    Text { visible: page.devs.length === 0; text: "No devices listed."; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
    Repeater {
        model: page.devs
        delegate: Rectangle {
            required property var modelData
            readonly property string pkg: page.recommend(modelData)
            Layout.fillWidth: true
            implicitHeight: row.implicitHeight + 20
            color: "transparent"
            border.color: modelData.driver === "" ? Theme.danger : Theme.accentDim
            RowLayout {
                id: row
                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 12
                spacing: 10
                Column {
                    Layout.fillWidth: true
                    Text { width: parent.width; text: modelData.name; wrapMode: Text.WordWrap; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        text: modelData.kind + "  ·  " + modelData.slot + "  ·  "
                              + (modelData.driver !== "" ? "driver in use: " + modelData.driver : "NO DRIVER LOADED")
                        color: modelData.driver === "" ? Theme.danger : Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall
                    }
                }
                HudButton {
                    visible: pkg !== ""
                    text: modelData.driver === "" ? "Install driver" : "Reinstall / update"
                    primary: modelData.driver === ""
                    enabled: !inst.running
                    onClicked: { log.clear(); log.append("Installing " + pkg + "…"); inst.run("pkexec", ["/usr/bin/mux-system-helper", "driver-install", pkg]) }
                }
            }
        }
    }

    RowLayout {
        Layout.topMargin: 8
        HudButton { text: "Rescan"; iconName: "refresh"; onClicked: page.refresh() }
        HudButton {
            text: "Check firmware updates"; iconName: "wrench"; enabled: !inst.running
            onClicked: { log.clear(); log.append("Checking for firmware updates (fwupd)…"); inst.run("pkexec", ["/usr/bin/mux-system-helper", "firmware-update"]) }
        }
    }
    LogBox { id: log; Layout.fillWidth: true; visible: text !== "" }

    Text { text: "USB devices"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 8; visible: page.usb !== "" }
    Text { visible: page.usb !== ""; Layout.fillWidth: true; text: page.usb; wrapMode: Text.WrapAnywhere; color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
}
