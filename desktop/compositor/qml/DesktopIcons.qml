import QtQuick
import Mux

Column {
    id: icons
    spacing: 14

    property int selected: -1

    readonly property var entries: {
        const list = [
            { icon: "computer", label: "Computer", run: () => ProcessLauncher.openFolder("/") },
            { icon: "home", label: "Home", run: () => ProcessLauncher.openFolder(FileOps.homePath()) },
            { icon: "trash", label: "Trash", run: () => ProcessLauncher.openFolder(FileOps.trashPath()) },
            { icon: "store", label: "Software Store", run: () => ProcessLauncher.openSoftwareStore() },
            { icon: "settings", label: "Settings", run: () => ProcessLauncher.openSettings() }
        ]
        if (SystemInfo.liveSession)
            list.unshift({ icon: "cube", label: "Install muxOS", run: () => ProcessLauncher.launchProgram("mux-installer") })
        return list
    }

    Repeater {
        model: icons.entries
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: 104
            height: 104

            Rectangle {
                anchors.fill: parent
                color: icons.selected === index ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
            }
            Column {
                anchors.centerIn: parent
                spacing: 8
                HudIcon { name: cell.modelData.icon; size: 52; anchors.horizontalCenter: parent.horizontalCenter }
                Text {
                    width: cell.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    text: cell.modelData.label
                    color: Theme.accent
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.fontNormal - 1
                }
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                onClicked: icons.selected = cell.index
                onDoubleClicked: cell.modelData.run()
            }
        }
    }
}
