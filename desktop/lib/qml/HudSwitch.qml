import QtQuick

Item {
    id: control
    property bool checked: false
    signal toggled()

    implicitWidth: 52
    implicitHeight: 26
    activeFocusOnTab: true
    Keys.onSpacePressed: control.flip()

    function flip() {
        checked = !checked
        toggled()
    }

    Rectangle {
        anchors.fill: parent
        color: control.checked ? Theme.accentSoft : "transparent"
        border.color: Theme.accent
        border.width: control.activeFocus ? 2 : 1
        Rectangle {
            width: 18
            height: 18
            y: 4
            x: control.checked ? parent.width - width - 4 : 4
            color: control.checked ? Theme.accent : Theme.accentDim
            Behavior on x { NumberAnimation { duration: 120 } }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: control.flip()
    }
}
