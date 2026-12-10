import QtQuick

// Popup-style menu drawn in the scene (works inside the compositor where Popup windows do not).
Item {
    id: menu

    property var model: []
    readonly property bool hovered: hoverArea.hovered
    signal triggered(var entry)

    implicitWidth: 270
    implicitHeight: col.implicitHeight + 16
    width: implicitWidth
    height: implicitHeight

    HoverHandler { id: hoverArea }

    HudFrame {
        anchors.fill: parent
        cut: 10
        fillColor: Theme.menuFill
    }

    Column {
        id: col
        x: 8
        y: 8
        width: parent.width - 16
        Repeater {
            model: menu.model
            delegate: HudMenuItem {
                required property var modelData
                entry: modelData
                onTriggered: (e) => menu.triggered(e)
            }
        }
    }
}
