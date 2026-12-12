import QtQuick
import QtQuick.Controls.Basic
import Mux

// Read-only scrolling log; append lines with log.append("text").
Rectangle {
    id: box
    property alias text: edit.text
    function append(line) { edit.text += (edit.text === "" ? "" : "\n") + line; flick.contentY = Math.max(0, flick.contentHeight - flick.height) }
    function clear() { edit.text = "" }
    implicitHeight: 160
    color: Theme.fieldFill
    border.color: Theme.accentDim
    clip: true
    Flickable {
        id: flick
        anchors.fill: parent; anchors.margins: 8
        contentWidth: width; contentHeight: edit.implicitHeight
        TextEdit {
            id: edit
            width: flick.width
            readOnly: true; wrapMode: TextEdit.WrapAnywhere
            color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall
            selectByMouse: true
        }
        ScrollBar.vertical: HudScrollBar {}
    }
}
