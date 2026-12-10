import QtQuick
import QtQuick.Controls.Basic

TextField {
    id: ctl

    property string iconName
    property bool showAction: false
    property string actionIcon: "arrow-right"
    signal actionTriggered()

    color: Theme.accent
    placeholderTextColor: Theme.textDim
    selectionColor: Theme.accent
    selectedTextColor: Theme.bg
    font.family: Theme.uiFont
    font.pixelSize: Theme.fontLarge - 2
    leftPadding: iconName !== "" ? 56 : 16
    rightPadding: showAction ? 72 : 16
    topPadding: 12
    bottomPadding: 12
    verticalAlignment: TextInput.AlignVCenter

    background: Rectangle {
        implicitHeight: 52
        color: Theme.fieldFill
        border.color: ctl.activeFocus ? Theme.accent : Theme.accentDim
        border.width: ctl.activeFocus ? 2 : 1

        HudIcon {
            visible: ctl.iconName !== ""
            name: ctl.iconName
            size: 22
            x: 18
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle {
            visible: ctl.showAction
            width: 1
            height: parent.height
            anchors.right: parent.right
            anchors.rightMargin: 56
            color: Theme.accent
        }
        Item {
            visible: ctl.showAction
            width: 56
            height: parent.height
            anchors.right: parent.right
            HudIcon {
                name: ctl.actionIcon
                size: 24
                anchors.centerIn: parent
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ctl.actionTriggered()
            }
        }
    }
}
