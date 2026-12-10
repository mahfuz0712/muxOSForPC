import QtQuick
import QtQuick.Controls.Basic

ScrollBar {
    id: bar
    implicitWidth: 10
    implicitHeight: 10
    contentItem: Rectangle {
        implicitWidth: 8
        implicitHeight: 8
        color: bar.pressed ? Theme.accent : Theme.accentDim
        opacity: bar.size < 1.0 ? 0.9 : 0.0
    }
    background: Rectangle { color: "transparent" }
}
