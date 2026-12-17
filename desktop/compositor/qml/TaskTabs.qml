import QtQuick
import Mux

// One icon per open window. Click: focus / restore / minimize.
Row {
    id: tabs

    required property var shell
    spacing: 6

    Repeater {
        model: tabs.shell.surfaces
        delegate: Item {
            id: tab
            required property var shellSurface
            required property int index
            required property string appId
            required property bool minimized
            required property int zOrder
            readonly property bool isActive: !minimized && zOrder === tabs.shell.zTop

            width: 34
            height: 30

            Rectangle {
                anchors.fill: parent
                color: ma.containsMouse ? Theme.hoverFill : "transparent"
            }
            Image {
                anchors.centerIn: parent
                width: 22
                height: 22
                sourceSize: Qt.size(44, 44)
                opacity: tab.minimized ? 0.5 : 1.0
                source: "image://icon/" + (tab.appId !== "" ? tab.appId
                                            : (tab.shellSurface && tab.shellSurface.toplevel && tab.shellSurface.toplevel.appId
                                               ? tab.shellSurface.toplevel.appId : "application-x-executable"))
            }
            Rectangle {
                visible: tab.isActive
                anchors.bottom: parent.bottom
                width: parent.width
                height: 2
                color: Theme.accent
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (tab.minimized)
                        tabs.shell.raiseWindow(tab.index)
                    else if (tab.isActive)
                        tabs.shell.surfaces.setProperty(tab.index, "minimized", true)
                    else
                        tabs.shell.raiseWindow(tab.index)
                }
            }
        }
    }
}
