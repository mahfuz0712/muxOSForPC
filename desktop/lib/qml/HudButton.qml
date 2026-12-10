import QtQuick

Item {
    id: control

    property string text
    property string iconName
    property bool primary: false
    property bool danger: false
    property real cut: 8
    readonly property alias hovered: area.containsMouse
    readonly property alias pressed: area.pressed
    signal clicked()

    readonly property color tone: danger ? Theme.danger : Theme.accent

    implicitWidth: row.implicitWidth + 32
    implicitHeight: 40
    activeFocusOnTab: true
    opacity: enabled ? 1.0 : 0.4

    Keys.onReturnPressed: control.clicked()
    Keys.onSpacePressed: control.clicked()

    HudFrame {
        anchors.fill: parent
        cut: control.cut
        glow: control.hovered || control.activeFocus
        borderColor: control.tone
        fillColor: control.primary ? control.tone
                   : control.pressed ? Theme.accentSoft
                   : control.hovered ? Theme.hoverFill : "transparent"
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        HudIcon {
            visible: control.iconName !== ""
            name: control.iconName
            size: 18
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: control.text !== ""
            text: control.text
            color: control.primary ? Theme.bg : control.tone
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: control.clicked()
    }

    Accessible.role: Accessible.Button
    Accessible.name: control.text
    Accessible.onPressAction: control.clicked()
}
