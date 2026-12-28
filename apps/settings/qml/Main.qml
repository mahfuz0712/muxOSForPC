import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Mux

Window {
    id: win
    width: 980
    height: 640
    minimumWidth: 360
    minimumHeight: 320
    visible: true
    color: Theme.windowFill
    title: "Settings"

    readonly property var pages: [
        { id: "appearance", name: "Appearance", icon: "palette", url: "pages/AppearancePage.qml" },
        { id: "display",    name: "Display",    icon: "display", url: "pages/DisplayPage.qml" },
        { id: "wifi",       name: "Wi-Fi",      icon: "wifi",    url: "pages/NetworkPage.qml", mode: "wifi" },
        { id: "ethernet",   name: "Ethernet",   icon: "globe",   url: "pages/NetworkPage.qml", mode: "ethernet" },
        { id: "bluetooth",  name: "Bluetooth",  icon: "bluetooth", url: "pages/BluetoothPage.qml" },
        { id: "sound",      name: "Sound",      icon: "sound",   url: "pages/SoundPage.qml" },
        { id: "input",      name: "Mouse & Touchpad", icon: "keyboard", url: "pages/InputPage.qml" },
        { id: "battery",    name: "Battery",    icon: "battery", url: "pages/BatteryPage.qml" },
        { id: "power",      name: "Power & Lock", icon: "power", url: "pages/PowerPage.qml" },
        { id: "dock",       name: "Dock",       icon: "apps",    url: "pages/DockPage.qml" },
        { id: "devices",    name: "Devices & Drivers", icon: "wrench", url: "pages/DevicesPage.qml" },
        { id: "software",   name: "zApps Store",   icon: "store",   url: "pages/SoftwarePage.qml" },
        { id: "account",    name: "Account",    icon: "user",    url: "pages/AccountPage.qml" },
        { id: "about",      name: "About",      icon: "info",    url: "pages/AboutPage.qml" }
    ]
    property int current: 0
    // Narrow windows: sidebar collapses to icons only.
    readonly property bool compact: width < 640

    Component.onCompleted: {
        // mux-settings --page <id>
        const args = Qt.application.arguments
        const i = args.indexOf("--page")
        if (i >= 0 && i + 1 < args.length) {
            for (let k = 0; k < pages.length; ++k)
                if (pages[k].id === args[i + 1] || (args[i + 1] === "network" && pages[k].id === "wifi")) current = k
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        HudFrame {
            Layout.fillHeight: true
            Layout.preferredWidth: win.compact ? 64 : 220
            Flickable {
                anchors.fill: parent
                anchors.margins: 8
                contentHeight: sideCol.implicitHeight
                clip: true
            Column {
                id: sideCol
                width: parent.width
                spacing: 4
                Repeater {
                    model: win.pages
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: parent.width
                        height: 44
                        color: index === win.current ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
                        border.color: index === win.current ? Theme.accent : "transparent"
                        border.width: 1
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            spacing: 12
                            HudIcon { name: modelData.icon; size: 22; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                visible: !win.compact
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                color: Theme.accent
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.fontNormal
                            }
                        }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: win.current = index }
                    }
                }
            }
            }
        }

        HudFrame {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Flickable {
                anchors.fill: parent
                anchors.margins: 16
                contentWidth: width
                contentHeight: loader.item ? loader.item.implicitHeight : 0
                clip: true
                ScrollBar.vertical: HudScrollBar {}
                Loader {
                    id: loader
                    width: parent.width
                    source: win.pages[win.current].url
                    onLoaded: {
                        if (item && item.pickFileRequested) item.pickFileRequested.connect(win.pickFile)
                        if (item && item.mode !== undefined && win.pages[win.current].mode) item.mode = win.pages[win.current].mode
                    }
                }
            }
        }
    }

    // Pages ask for a file with: pickFileRequested(function (path) { ... })
    property var pickCallback: null
    function pickFile(cb) { pickCallback = cb; picker.show("", "") }
    FilePicker {
        id: picker
        mode: "open"
        nameFilters: ["*.deb"]
        onAccepted: (path) => { if (win.pickCallback) win.pickCallback(path) }
    }
}
