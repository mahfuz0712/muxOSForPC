import QtQuick
import QtQuick.Controls.Basic

Slider {
    id: control
    implicitHeight: 28

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 4
        color: Theme.accentSoft
        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            color: Theme.accent
        }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: 16
        height: 16
        rotation: 45
        color: control.pressed ? Theme.accent : Theme.bg
        border.color: Theme.accent
        border.width: 2
    }
}
