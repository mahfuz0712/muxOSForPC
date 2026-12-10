import QtQuick
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell
import Mux

// Server-side window decoration + the client surface. One instance per XDG toplevel.
Item {
    id: frame

    // roles of the Shell.surfaces ListModel
    required property var shellSurface
    required property int index
    required property bool minimized
    required property int zOrder
    // the Shell root item
    required property var shell

    readonly property var toplevel: shellSurface.toplevel
    readonly property bool ssd: toplevel !== null && toplevel.decorationMode === XdgToplevel.ServerSideDecoration
    readonly property int titleH: ssd ? 40 : 0
    readonly property int bw: ssd ? 2 : 0
    readonly property bool active: !minimized && zOrder === shell.zTop

    property bool maximized: false
    property point restorePos: Qt.point(0, 0)
    property size restoreSize: Qt.size(0, 0)

    width: surfaceItem.width + 2 * bw
    height: surfaceItem.height + titleH + bw
    z: zOrder
    visible: !minimized

    Component.onCompleted: {
        x = 140 + (index % 8) * 34
        y = shell.panelHeight + 40 + (index % 8) * 34
        shell.raiseWindow(index)
    }

    onActiveChanged: if (active) surfaceItem.takeFocus()

    function toggleMaximize() {
        if (!toplevel)
            return
        if (!maximized) {
            restorePos = Qt.point(x, y)
            restoreSize = Qt.size(surfaceItem.width, surfaceItem.height)
            x = 0
            y = shell.panelHeight
            toplevel.sendMaximized(Qt.size(shell.width - 2 * bw, shell.workHeight - titleH - bw))
            maximized = true
        } else {
            toplevel.sendUnmaximized(restoreSize)
            x = restorePos.x
            y = restorePos.y
            maximized = false
        }
    }

    Connections {
        target: frame.toplevel
        function onSetMaximized() { if (!frame.maximized) frame.toggleMaximize() }
        function onUnsetMaximized() { if (frame.maximized) frame.toggleMaximize() }
        function onSetMinimized() { frame.shell.surfaces.setProperty(frame.index, "minimized", true) }
    }

    // ---- decoration ---------------------------------------------------------------------------
    HudFrame {
        visible: frame.ssd
        anchors.fill: parent
        cut: 0
        cutTL: 12
        cutTR: 12
        glow: frame.active
        borderColor: frame.active ? Theme.accent : Theme.accentDim
        fillColor: Theme.bg
    }

    Item {
        id: titleBar
        visible: frame.ssd
        width: parent.width
        height: frame.titleH

        Image {
            id: appIcon
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            sourceSize: Qt.size(44, 44)
            source: "image://icon/" + (frame.toplevel && frame.toplevel.appId ? frame.toplevel.appId : "application-x-executable")
        }
        Text {
            anchors.left: appIcon.right
            anchors.leftMargin: 12
            anchors.right: buttons.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: frame.toplevel ? frame.toplevel.title : ""
            color: frame.active ? Theme.accent : Theme.textDim
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal
        }

        DragHandler {
            target: frame
            enabled: !frame.maximized
            onActiveChanged: if (active) frame.shell.raiseWindow(frame.index)
        }
        TapHandler {
            acceptedButtons: Qt.LeftButton
            onDoubleTapped: frame.toggleMaximize()
        }

        Row {
            id: buttons
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            Repeater {
                model: [
                    { icon: "minimize", action: "min" },
                    { icon: frame.maximized ? "restore" : "maximize", action: "max" },
                    { icon: "close", action: "close" }
                ]
                delegate: Item {
                    required property var modelData
                    width: 26
                    height: 26
                    Rectangle {
                        anchors.fill: parent
                        color: bma.containsMouse ? (modelData.action === "close" ? Qt.rgba(1, 0.33, 0.44, 0.25) : Theme.hoverFill) : "transparent"
                    }
                    HudIcon { name: modelData.icon; size: 18; anchors.centerIn: parent }
                    MouseArea {
                        id: bma
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (modelData.action === "min")
                                frame.shell.surfaces.setProperty(frame.index, "minimized", true)
                            else if (modelData.action === "max")
                                frame.toggleMaximize()
                            else if (frame.toplevel)
                                frame.toplevel.sendClose()
                        }
                    }
                }
            }
        }
    }

    // ---- client surface -----------------------------------------------------------------------
    ShellSurfaceItem {
        id: surfaceItem
        x: frame.bw
        y: frame.titleH
        shellSurface: frame.shellSurface
        autoCreatePopupItems: true
        moveItem: frame              // lets client-side-decorated apps drag the window
        onSurfaceDestroyed: frame.shell.surfaces.remove(frame.index)
        onActiveFocusChanged: if (activeFocus) frame.shell.raiseWindow(frame.index)
    }

    // ---- resize handles (server-side decorated windows only) -----------------------------------
    component Grip: MouseArea {
        property var owner          // the WindowFrame
        property var surf           // its ShellSurfaceItem
        property int dx: 0          // 1 = affects width
        property int dy: 0          // 1 = affects height
        property point startPos
        property size startSize
        enabled: owner.ssd && !owner.maximized
        hoverEnabled: true
        cursorShape: dx && dy ? Qt.SizeFDiagCursor : (dx ? Qt.SizeHorCursor : Qt.SizeVerCursor)
        onPressed: (m) => {
            startPos = mapToItem(owner.parent, m.x, m.y)
            startSize = Qt.size(surf.width, surf.height)
        }
        onPositionChanged: (m) => {
            if (!pressed || !owner.toplevel)
                return
            const p = mapToItem(owner.parent, m.x, m.y)
            owner.toplevel.sendResizing(Qt.size(
                dx ? Math.max(240, startSize.width + p.x - startPos.x) : startSize.width,
                dy ? Math.max(140, startSize.height + p.y - startPos.y) : startSize.height))
        }
    }

    Grip { owner: frame; surf: surfaceItem; dx: 1; width: 6; height: parent.height - 16; anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: frame.titleH }
    Grip { owner: frame; surf: surfaceItem; dy: 1; height: 6; width: parent.width - 16; anchors.bottom: parent.bottom; anchors.left: parent.left }
    Grip { owner: frame; surf: surfaceItem; dx: 1; dy: 1; width: 16; height: 16; anchors.right: parent.right; anchors.bottom: parent.bottom }
}
