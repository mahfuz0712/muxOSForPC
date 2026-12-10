import QtQuick
import Mux

// Full application launcher: search + categories + app grid (see docs/design-language.md).
Item {
    id: launcher

    signal closeRequested()
    signal powerRequested()

    property string category: ""      // "" = all apps
    anchors.fill: parent

    readonly property var sidebar: [
        { label: "All Apps", icon: "apps", value: "" },
        { label: "Accessories", icon: "wrench", value: "Accessories" },
        { label: "Development", icon: "code", value: "Development" },
        { label: "Graphics", icon: "palette", value: "Graphics" },
        { label: "Internet", icon: "globe", value: "Internet" },
        { label: "Multimedia", icon: "play", value: "Multimedia" },
        { label: "Office", icon: "document", value: "Office" },
        { label: "Settings", icon: "settings", value: "Settings" },
        { label: "System", icon: "terminal", value: "System" },
        { label: "Utilities", icon: "cube", value: "Utilities" }
    ]

    onVisibleChanged: {
        if (visible) {
            search.text = ""
            category = ""
            apps.reload()
            search.forceActiveFocus()
        }
    }

    DesktopEntryModel {
        id: apps
        search: search.text
        category: launcher.category
    }

    // click outside the box closes the launcher
    MouseArea { anchors.fill: parent; onClicked: launcher.closeRequested() }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.35) }

    HudFrame {
        id: box
        x: (parent.width - width) / 2
        y: Theme.panelHeight + 24
        width: Math.min(parent.width - 60, 1220)
        height: Math.min(parent.height - Theme.panelHeight - 130, 720)
        cut: 14
        fillColor: Qt.rgba(0, 0.02, 0.03, 0.96)

        MouseArea { anchors.fill: parent }   // swallow clicks inside

        HudTextField {
            id: search
            x: 30
            y: 22
            width: parent.width - 60
            iconName: "search"
            placeholderText: "Search applications, files, settings..."
            onAccepted: if (apps.count > 0) { apps.launch(0); launcher.closeRequested() }
            Keys.onEscapePressed: launcher.closeRequested()
        }

        Column {
            id: side
            x: 30
            y: 100
            width: 220
            spacing: 4
            Repeater {
                model: launcher.sidebar
                delegate: Rectangle {
                    required property var modelData
                    width: side.width
                    height: 46
                    color: launcher.category === modelData.value ? Theme.accentSoft
                           : (ma.containsMouse ? Theme.hoverFill : "transparent")
                    Row {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14
                        HudIcon { name: modelData.icon; size: 24 }
                        Text {
                            text: modelData.label
                            color: Theme.accent
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.fontNormal
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: launcher.category = modelData.value
                    }
                }
            }
        }

        HudSeparator { x: 30; y: box.height - 78; width: 220 }

        Rectangle {
            x: 30
            y: box.height - 70
            width: 220
            height: 46
            color: pma.containsMouse ? Theme.hoverFill : "transparent"
            Row {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14
                HudIcon { name: "power"; size: 24 }
                Text {
                    text: "Power"
                    color: Theme.accent
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.fontNormal
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: pma
                anchors.fill: parent
                hoverEnabled: true
                onClicked: launcher.powerRequested()
            }
        }

        HudSeparator { vertical: true; x: 266; y: 100; height: box.height - 130 }

        GridView {
            id: grid
            x: 284
            y: 100
            width: box.width - 284 - 24
            height: box.height - 124
            cellWidth: 150
            cellHeight: 124
            clip: true
            model: apps
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: cell
                required property int index
                required property string name
                required property string icon
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    color: ama.containsMouse ? Theme.hoverFill : "transparent"
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 52
                        height: 52
                        sourceSize: Qt.size(104, 104)
                        source: "image://icon/" + cell.icon
                    }
                    Text {
                        width: cell.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: cell.name
                        color: Theme.accent
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.fontNormal - 2
                    }
                }
                MouseArea {
                    id: ama
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        apps.launch(cell.index)
                        launcher.closeRequested()
                    }
                }
            }
        }
    }
}
