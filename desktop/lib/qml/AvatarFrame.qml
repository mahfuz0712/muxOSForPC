import QtQuick

// Square avatar with HUD corner brackets. Falls back to the built-in user glyph.
Item {
    id: root

    property url source
    property real size: 136
    readonly property real bracket: size * 0.16

    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        color: "#021018"
    }

    Image {
        visible: root.source.toString() !== ""
        anchors.fill: parent
        anchors.margins: 6
        source: root.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    HudIcon {
        visible: root.source.toString() === ""
        name: "user"
        size: root.size * 0.78
        anchors.centerIn: parent
    }

    // corner brackets
    Repeater {
        model: [
            {ax: 0, ay: 0}, {ax: 1, ay: 0}, {ax: 0, ay: 1}, {ax: 1, ay: 1}
        ]
        delegate: Item {
            required property var modelData
            x: modelData.ax ? root.width - root.bracket : 0
            y: modelData.ay ? root.height - root.bracket : 0
            width: root.bracket
            height: root.bracket
            Rectangle {
                width: parent.width; height: 2
                y: modelData.ay ? parent.height - 2 : 0
                color: Theme.accent
            }
            Rectangle {
                width: 2; height: parent.height
                x: modelData.ax ? parent.width - 2 : 0
                color: Theme.accent
            }
        }
    }
}
