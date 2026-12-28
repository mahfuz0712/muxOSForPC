import QtQuick

// Simple drop-down. `model` is a list of strings, or of {text, value} objects.
Item {
    id: combo

    property var model: []
    property int currentIndex: -1
    property string placeholder: ""
    readonly property var currentEntry: currentIndex >= 0 && currentIndex < model.length ? model[currentIndex] : null
    readonly property string currentText: currentEntry === null ? placeholder
                                           : (typeof currentEntry === "string" ? currentEntry : currentEntry.text)
    readonly property var currentValue: currentEntry === null ? undefined
                                           : (typeof currentEntry === "string" ? currentEntry : currentEntry.value)
    property bool open: false
    property int maxVisibleItems: 8
    signal activated(int index)

    implicitWidth: 260
    implicitHeight: 44
    z: open ? 100 : 0

    HudFrame {
        anchors.fill: parent
        cut: 6
        glow: combo.open
        fillColor: Theme.fieldFill
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 14
        width: parent.width - 52
        elide: Text.ElideRight
        text: combo.currentText
        color: combo.currentEntry === null ? Theme.textDim : Theme.accent
        font.family: Theme.uiFont
        font.pixelSize: Theme.fontNormal
    }
    HudIcon {
        name: "chevron-down"
        size: 20
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: combo.open = !combo.open
    }

    // The list lives in the window's top-level item so rows below the combo box can never paint over it.
    Item {
        id: layer
        visible: combo.open
        parent: combo.Window.contentItem
        anchors.fill: parent
        z: 10000
        property point pos: Qt.point(0, 0)
        function place() {
            if (!parent) return
            const p = combo.mapToItem(parent, 0, combo.height + 4)
            let y = p.y
            const h = popup.height
            if (y + h > parent.height - 4) y = Math.max(4, combo.mapToItem(parent, 0, 0).y - h - 4)   // flip upwards
            pos = Qt.point(p.x, y)
        }
        Connections { target: combo; function onOpenChanged() { if (combo.open) layer.place() } }
        MouseArea { anchors.fill: parent; onPressed: combo.open = false }   // click outside closes
        Rectangle {
            id: popup
            x: layer.pos.x
            y: layer.pos.y
            width: combo.width
        height: Math.min(combo.model.length, combo.maxVisibleItems) * 38 + 2
        color: Theme.menuFill
        border.color: Theme.accent
        clip: true

        ListView {
            anchors.fill: parent
            anchors.margins: 1
            model: combo.model
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 38
                color: ma.containsMouse ? Theme.hoverFill : (index === combo.currentIndex ? Theme.accentSoft : "transparent")
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 14
                    width: parent.width - 28
                    elide: Text.ElideRight
                    text: typeof modelData === "string" ? modelData : modelData.text
                    color: Theme.accent
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.fontNormal - 1
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        combo.currentIndex = index
                        combo.open = false
                        combo.activated(index)
                    }
                }
            }
        }
    }
    }
}
