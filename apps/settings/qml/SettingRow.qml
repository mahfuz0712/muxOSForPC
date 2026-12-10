import QtQuick
import QtQuick.Layouts
import Mux

// A label + optional description on the left, the control (default content) on the right.
Item {
    id: row
    property string title
    property string description
    default property alias control: slot.data

    Layout.fillWidth: true
    implicitHeight: Math.max(56, textCol.implicitHeight + 20)

    Column {
        id: textCol
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            width: parent.width
            text: row.title
            color: Theme.accent
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: row.description !== ""
            text: row.description
            color: Theme.textDim
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.WordWrap
        }
    }
    Item {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.accentSoft
    }
}
