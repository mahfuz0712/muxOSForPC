import QtQuick
import Mux

// Full-screen application launcher (GNOME-style): search on top, category chips, big app grid.
// Right-click an app to pin / unpin it in the dock.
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

    // ---- pin helpers (shared list with the dock: [dock] pinned) ----
    function pinnedList() {
        return String(Config.value("dock", "pinned", "files,terminal,browser,store,settings")).split(",").map(x => x.trim()).filter(x => x !== "")
    }
    property int menuRow: -1
    property string menuId: ""
    property point menuAt: Qt.point(0, 0)

    Keys.onEscapePressed: launcher.closeRequested()

    // dim, almost opaque backdrop; a click on empty space closes
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.93) }
    MouseArea { anchors.fill: parent; onClicked: { if (launcher.menuRow >= 0) launcher.menuRow = -1; else launcher.closeRequested() } }

    HudTextField {
        id: search
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.panelHeight + 28
        width: Math.min(parent.width - 80, 620)
        iconName: "search"
        placeholderText: "Type to search applications..."
        onAccepted: if (apps.count > 0) { apps.launch(0); launcher.closeRequested() }
        Keys.onEscapePressed: launcher.closeRequested()
    }

    // category chips
    Flow {
        id: chips
        anchors.horizontalCenter: parent.horizontalCenter
        y: search.y + search.height + 16
        width: Math.min(parent.width - 80, 1000)
        spacing: 8
        Repeater {
            model: launcher.sidebar
            delegate: Rectangle {
                required property var modelData
                width: lab.implicitWidth + 28
                height: 34
                color: launcher.category === modelData.value ? Theme.accentSoft : (cma.containsMouse ? Theme.hoverFill : "transparent")
                border.color: launcher.category === modelData.value ? Theme.accent : Theme.accentDim
                Text {
                    id: lab
                    anchors.centerIn: parent
                    text: modelData.label
                    color: Theme.accent
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.fontNormal - 2
                }
                MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: launcher.category = modelData.value }
            }
        }
    }

    GridView {
        id: grid
        anchors.horizontalCenter: parent.horizontalCenter
        y: chips.y + chips.height + 20
        readonly property int cols: Math.max(3, Math.floor(Math.min(launcher.width - 80, 1300) / 160))
        width: cols * 160
        height: launcher.height - y - 70
        cellWidth: 160
        cellHeight: 140
        clip: true
        model: apps
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: cell
            required property int index
            required property string name
            required property string icon
            required property string desktopId
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                color: ama.containsMouse ? Theme.hoverFill : "transparent"
            }
            Column {
                anchors.centerIn: parent
                spacing: 10
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64
                    height: 64
                    sourceSize: Qt.size(128, 128)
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
                    font.pixelSize: Theme.fontNormal - 1
                }
            }
            MouseArea {
                id: ama
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (m) => {
                    if (m.button === Qt.RightButton) {
                        const p = ama.mapToItem(launcher, m.x, m.y)
                        launcher.menuAt = Qt.point(Math.min(p.x, launcher.width - 290), Math.min(p.y, launcher.height - 80))
                        launcher.menuId = cell.desktopId
                        launcher.menuRow = cell.index
                    } else {
                        apps.launch(cell.index)
                        launcher.closeRequested()
                    }
                }
            }
        }
    }

    HudMenu {
        visible: launcher.menuRow >= 0
        x: launcher.menuAt.x
        y: launcher.menuAt.y
        z: 10
        model: [ launcher.pinnedList().indexOf(launcher.menuId) >= 0
                 ? { id: "unpin", text: "Unpin from dock", icon: "close" }
                 : { id: "pin", text: "Pin to dock", icon: "plus" } ]
        onTriggered: (e) => {
            const l = launcher.pinnedList()
            if (e.id === "pin" && l.indexOf(launcher.menuId) < 0) Config.setValue("dock", "pinned", l.concat([launcher.menuId]).join(","))
            else if (e.id === "unpin") Config.setValue("dock", "pinned", l.filter(x => x !== launcher.menuId).join(","))
            launcher.menuRow = -1
        }
    }

    // power button, bottom right
    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        width: 130
        height: 42
        color: pma.containsMouse ? Theme.hoverFill : "transparent"
        border.color: Theme.accentDim
        Row {
            anchors.centerIn: parent
            spacing: 10
            HudIcon { name: "power"; size: 22 }
            Text { text: "Power"; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: launcher.powerRequested() }
    }
}
