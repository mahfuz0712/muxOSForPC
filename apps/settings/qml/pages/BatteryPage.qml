import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property var info: ({})
    property string message: ""

    function refresh() {
        probe.run("sh", ["-c", "b=$(upower -e 2>/dev/null | grep -i BAT | head -n1); [ -n \"$b\" ] && upower -i \"$b\""])
    }
    Component.onCompleted: { QuickSettings.refresh(); refresh() }
    Timer { interval: 5000; repeat: true; running: true; onTriggered: page.refresh() }

    Proc {
        id: probe
        onFinished: (code, out) => {
            const m = {}
            for (const l of out.split("\n")) {
                const i = l.indexOf(":")
                if (i > 0) m[l.slice(0, i).trim()] = l.slice(i + 1).trim()
            }
            page.info = m
        }
    }

    Text { text: "Battery"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    Text {
        visible: !SystemStatus.hasBattery
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "No battery found: this looks like a desktop computer or the battery is not reported by the firmware."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }
    SettingRow {
        visible: SystemStatus.hasBattery
        title: "Charge"
        description: page.info["state"] ? page.info["state"] : ""
        Text {
            text: SystemStatus.batteryPercent + "%"
            color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
        }
    }
    SettingRow {
        visible: SystemStatus.hasBattery && (page.info["time to empty"] || page.info["time to full"])
        title: page.info["time to empty"] ? "Time remaining" : "Time until full"
        Text {
            text: page.info["time to empty"] || page.info["time to full"] || ""
            color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
        }
    }
    SettingRow {
        visible: SystemStatus.hasBattery && !!page.info["capacity"]
        title: "Battery health"
        description: "Capacity compared with a new battery."
        Text {
            text: page.info["capacity"] || ""
            color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
        }
    }
    SettingRow {
        visible: SystemStatus.hasBattery && !!page.info["energy-rate"]
        title: "Power draw"
        Text {
            text: page.info["energy-rate"] || ""
            color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
        }
    }

    Text { text: "Power mode"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 6 }
    Text {
        visible: !QuickSettings.powerSaverAvailable
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Unavailable: the power-profiles-daemon service is not running, so the power mode cannot be changed."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }
    Repeater {
        model: QuickSettings.powerSaverAvailable ? [
            { id: "performance", name: "Performance", text: "Fastest. Uses more power and runs warmer." },
            { id: "balanced", name: "Balanced", text: "Good speed and battery life for everyday use." },
            { id: "power-saver", name: "Power saving", text: "Longest battery life; the computer may feel slower." } ] : []
        delegate: Rectangle {
            required property var modelData
            readonly property bool sel: QuickSettings.powerProfile === modelData.id
            Layout.fillWidth: true
            implicitHeight: 58
            color: sel ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
            border.color: sel ? Theme.accent : Theme.accentDim
            Column {
                anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 14
                Text { text: modelData.name; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; font.bold: sel }
                Text { text: modelData.text; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true
                onClicked: page.message = QuickSettings.setPowerProfile(modelData.id) ? "" : "This computer does not offer the " + modelData.name + " mode."
            }
        }
    }
    Text { visible: page.message !== ""; text: page.message; color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
}
