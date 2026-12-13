import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Mux
import MuxTerminal

ApplicationWindow {
    id: win
    width: 900
    height: 560
    minimumWidth: 320
    minimumHeight: 200
    visible: true
    title: term.title !== "" ? term.title : "Terminal"
    color: Theme.windowFill

    Component.onCompleted: {
        var args = Qt.application.arguments
        var i = args.indexOf("-e")
        if (i >= 0 && i + 1 < args.length)
            term.command = args.slice(i + 1)
        term.start()
        term.forceActiveFocus()
    }

    HudFrame {
        anchors.fill: parent
        anchors.margins: 6
        TerminalItem {
            id: term
            anchors.fill: parent
            anchors.margins: 8
            fontFamily: Theme.monoFont
            fontSize: 15
            foreground: "#cfe8ee"
            background: Theme.windowFill
            cursorColor: Theme.accent
            focus: true
            onFinished: Qt.quit()
        }
    }
}
