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
    color: Theme.bg
    title: "Settings"

    readonly property var pages: [
        { id: "appearance", name: "Appearance", icon: "palette", url: "pages/AppearancePage.qml" },
        { id: "sound",      name: "Sound",      icon: "sound",   url: "pages/SoundPage.qml" },
        { id: "power",      name: "Power & Lock", icon: "power", url: "pages/PowerPage.qml" },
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
                if (pages[k].id === args[i + 1]) current = k
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        HudFrame {
            Layout.fillHeight: true
            Layout.preferredWidth: win.compact ? 64 : 220
            Column {
                anchors.fill: parent
                anchors.margins: 8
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
                }
            }
        }
    }
}
