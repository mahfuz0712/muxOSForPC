import QtQuick
import QtQuick.Shapes

// Chamfered HUD frame. Children are placed inside the frame (default property).
Item {
    id: root

    property real cut: Theme.cut
    property real cutTL: cut
    property real cutTR: cut
    property real cutBR: cut
    property real cutBL: cut
    property color borderColor: Theme.accent
    property real borderWidth: Theme.borderWidth
    property color fillColor: "transparent"
    property bool glow: true

    default property alias content: contentItem.data

    readonly property var _points: {
        const i = borderWidth / 2
        const w = width - i
        const h = height - i
        return [
            Qt.point(i + cutTL, i),
            Qt.point(w - cutTR, i),
            Qt.point(w, i + cutTR),
            Qt.point(w, h - cutBR),
            Qt.point(w - cutBR, h),
            Qt.point(i + cutBL, h),
            Qt.point(i, h - cutBL),
            Qt.point(i, i + cutTL),
            Qt.point(i + cutTL, i)
        ]
    }

    Shape {
        anchors.fill: parent
        antialiasing: true

        ShapePath {
            id: glowPath
            strokeColor: Qt.rgba(root.borderColor.r, root.borderColor.g, root.borderColor.b, Theme.glowAlpha)
            strokeWidth: (root.glow && Theme.glowStrength > 0) ? root.borderWidth * 5 : 0
            fillColor: "transparent"
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root._points }
        }
        ShapePath {
            strokeColor: root.borderColor
            strokeWidth: root.borderWidth
            fillColor: root.fillColor
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root._points }
        }
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
