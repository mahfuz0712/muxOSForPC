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

    // snapped = maximized or tiled to a screen zone; the size before is kept to restore it
    property bool maximized: false
    property string tile: ""
    readonly property bool snapped: maximized || tile !== ""
    property point restorePos: Qt.point(0, 0)
    property size restoreSize: Qt.size(0, 0)
    property bool showFlyout: false

    width: surfaceItem.width + 2 * bw
    height: surfaceItem.height + titleH + bw
    z: zOrder
    visible: !minimized

    Component.onCompleted: {
        x = 140 + (index % 8) * 34
        y = shell.workTop + 24 + (index % 8) * 34
        shell.raiseWindow(index)
        fitTimer.start()
    }
    Component.onDestruction: if (shell.activeFrame === frame) shell.activeFrame = null

    onActiveChanged: {
        if (active) {
            surfaceItem.takeFocus()
            shell.activeFrame = frame
        }
    }

    // A window that opens bigger than the work area (between top bar and dock) is shrunk to fit.
    property bool fitted: false
    onHeightChanged: if (!fitted && height > 150) fitTimer.restart()
    Timer {
        id: fitTimer
        interval: 250
        onTriggered: {
            if (!frame.toplevel || frame.snapped) {
                frame.fitted = true
                return
            }
            if (frame.height < 150) {
                fitTimer.restart()      // the client has not drawn its first frame yet
                return
            }
            frame.fitted = true
            const maxW = frame.shell.width - 40
            const maxH = frame.shell.workHeight - 8
            if (frame.width > maxW || frame.height > maxH) {
                frame.x = Math.max(0, (frame.shell.width - Math.min(frame.width, maxW)) / 2)
                frame.y = frame.shell.workTop + 4
                frame.configureSize(Qt.size(Math.min(frame.width, maxW) - 2 * frame.bw,
                                            Math.min(frame.height, maxH) - frame.titleH - frame.bw), false)
            }
        }
    }

    function configureSize(sz, resizing) {
        if (!toplevel)
            return
        const st = []
        if (active) st.push(XdgToplevel.ActivatedState)
        if (resizing) st.push(XdgToplevel.ResizingState)
        toplevel.sendConfigure(sz, st)
    }

    // Put the window into one of the shell's zones: "max", "left", "right", "tl", "tr", "bl", "br", "l23", "r13", "l13", "c13".
    Timer { id: dbgTimer; interval: 1500; property string what: ""
        onTriggered: console.warn("WM: after " + what + " frame=" + frame.x + "," + frame.y + " " + frame.width + "x" + frame.height + " maximized=" + frame.maximized + " tile=" + frame.tile) }
    // Something in the Wayland shell moves a frame to y=0 when its maximized state changes; keep the zone position.
    property point wantPos: Qt.point(0, 0)
    Timer {
        id: posTimer
        interval: 120
        repeat: true
        property int ticks: 0
        onTriggered: {
            if (frame.snapped && (frame.x !== frame.wantPos.x || frame.y !== frame.wantPos.y)) {
                console.warn("WM: position was moved to " + frame.x + "," + frame.y + "; restoring")
                frame.x = frame.wantPos.x
                frame.y = frame.wantPos.y
            }
            if (++ticks > 12) stop()
        }
    }
    function snap(kind) {
        if (!toplevel)
            return
        const r = shell.zoneRect(kind)
        console.warn("WM: snap " + kind + " rect=" + r.x + "," + r.y + " " + r.width + "x" + r.height + " from y=" + y)
        dbgTimer.what = kind; dbgTimer.restart()
        if (!snapped) {
            restorePos = Qt.point(x, y)
            restoreSize = Qt.size(surfaceItem.width, surfaceItem.height)
        }
        x = r.x
        y = r.y
        wantPos = Qt.point(r.x, r.y)
        posTimer.ticks = 0
        posTimer.restart()
        const sz = Qt.size(Math.max(160, r.width - 2 * bw), Math.max(100, r.height - titleH - bw))
        if (kind === "max") {
            toplevel.sendMaximized(sz)
            maximized = true
            tile = ""
        } else {
            if (maximized) toplevel.sendUnmaximized(sz)
            configureSize(sz, false)
            maximized = false
            tile = kind
        }
    }

    function unsnap() {
        if (!toplevel || !snapped)
            return
        if (maximized)
            toplevel.sendUnmaximized(restoreSize)
        else
            configureSize(restoreSize, false)
        x = restorePos.x
        y = restorePos.y
        maximized = false
        tile = ""
    }

    function toggleMaximize() {
        if (maximized) unsnap(); else snap("max")
    }

    Connections {
        target: frame.toplevel
        function onSetMaximized() { console.warn("WM: client set-maximized"); if (!frame.maximized) frame.snap("max") }
        function onUnsetMaximized() { console.warn("WM: client unset-maximized"); if (frame.snapped) frame.unsnap() }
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
        fillColor: Theme.windowFill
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

        MouseArea {
            id: dragArea
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            property point startPtr
            property point startPos
            onPressed: (m) => {
                startPtr = mapToItem(frame.parent, m.x, m.y)
                startPos = Qt.point(frame.x, frame.y)
                frame.shell.raiseWindow(frame.index)
            }
            onPositionChanged: (m) => {
                if (!pressed)
                    return
                const p = mapToItem(frame.parent, m.x, m.y)
                if (frame.snapped) {
                    // drag a snapped window out: restore its size under the pointer
                    if (Math.abs(p.x - startPtr.x) + Math.abs(p.y - startPtr.y) < 8)
                        return
                    const ratio = Math.min(1, Math.max(0, (startPtr.x - frame.x) / Math.max(1, frame.width)))
                    frame.unsnap()
                    const rw = frame.restoreSize.width + 2 * frame.bw
                    startPos = Qt.point(p.x - ratio * rw, p.y - 20)
                    startPtr = p
                }
                frame.x = startPos.x + (p.x - startPtr.x)
                frame.y = Math.max(frame.shell.workTop, startPos.y + (p.y - startPtr.y))
                frame.shell.snapPreview = frame.shell.zoneAt(p.x, p.y)
            }
            onReleased: {
                const z = frame.shell.snapPreview
                frame.shell.snapPreview = null
                if (z && z.kind) frame.snap(z.kind)
            }
            onDoubleClicked: frame.toggleMaximize()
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
                        onContainsMouseChanged: {
                            if (modelData.action !== "max") return
                            if (containsMouse) { flyHide.stop(); frame.showFlyout = true } else flyHide.restart()
                        }
                        onClicked: {
                            frame.showFlyout = false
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

    // ---- snap layouts flyout (hover the maximize button) ---------------------------------------
    Timer { id: flyHide; interval: 350; onTriggered: frame.showFlyout = false }
    Item {
        id: flyout
        visible: frame.showFlyout && frame.ssd
        z: 50
        x: frame.width - width - 8
        y: frame.titleH + 2
        width: 4 * 76 + 5 * 8
        height: 64 + 16
        HoverHandler { onHoveredChanged: if (hovered) flyHide.stop(); else flyHide.restart() }
        HudFrame {
            anchors.fill: parent
            cut: 8
            fillColor: Theme.menuFill
        }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Repeater {
                model: [ ["left", "right"], ["l23", "r13"], ["l13", "c13", "r13b"], ["tl", "tr", "bl", "br"] ]
                delegate: Item {
                    required property var modelData
                    width: 76
                    height: 64
                    Rectangle { anchors.fill: parent; color: "transparent"; border.color: Theme.accentDim; border.width: 1 }
                    Repeater {
                        model: parent.modelData
                        delegate: Rectangle {
                            required property string modelData
                            readonly property rect zr: frame.shell.zoneRect(modelData)
                            x: 2 + (zr.x / frame.shell.width) * (parent.width - 4)
                            y: 2 + ((zr.y - frame.shell.workTop) / frame.shell.workHeight) * (parent.height - 4)
                            width: Math.max(2, (zr.width / frame.shell.width) * (parent.width - 4) - 2)
                            height: Math.max(2, (zr.height / frame.shell.workHeight) * (parent.height - 4) - 2)
                            color: zma.containsMouse ? Theme.accent : Theme.accentSoft
                            border.color: Theme.accent
                            border.width: 1
                            MouseArea {
                                id: zma
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: { frame.showFlyout = false; frame.snap(parent.modelData) }
                            }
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

    // ---- resize handles (server-side decorated windows only): all four edges and corners ---------
    component Grip: MouseArea {
        property int ex: 0          // -1 = left edge, 1 = right edge
        property int ey: 0          // -1 = top edge, 1 = bottom edge
        property point startPtr
        property size startSize
        property point startPos
        z: 20
        enabled: frame.ssd && !frame.maximized
        hoverEnabled: true
        cursorShape: (ex && ey) ? (ex === ey ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                                : (ex ? Qt.SizeHorCursor : Qt.SizeVerCursor)
        onPressed: (m) => {
            startPtr = mapToItem(frame.parent, m.x, m.y)
            startSize = Qt.size(surfaceItem.width, surfaceItem.height)
            startPos = Qt.point(frame.x, frame.y)
            frame.tile = ""
        }
        onPositionChanged: (m) => {
            if (!pressed)
                return
            const p = mapToItem(frame.parent, m.x, m.y)
            const w = Math.max(240, startSize.width + ex * (p.x - startPtr.x))
            const h = Math.max(140, startSize.height + ey * (p.y - startPtr.y))
            if (ex < 0) frame.x = startPos.x + (startSize.width - w)
            if (ey < 0) frame.y = Math.max(frame.shell.workTop, startPos.y + (startSize.height - h))
            frame.configureSize(Qt.size(w, h), true)
        }
        onReleased: frame.configureSize(Qt.size(surfaceItem.width, surfaceItem.height), false)
    }

    readonly property int g: 10     // grip thickness; half of it sits outside the window
    Grip { ex: -1; x: -frame.g / 2; y: frame.g; width: frame.g; height: frame.height - 2 * frame.g }
    Grip { ex: 1; x: frame.width - frame.g / 2; y: frame.g; width: frame.g; height: frame.height - 2 * frame.g }
    Grip { ey: -1; x: frame.g; y: -frame.g / 2; width: frame.width - 2 * frame.g; height: frame.g }
    Grip { ey: 1; x: frame.g; y: frame.height - frame.g / 2; width: frame.width - 2 * frame.g; height: frame.g }
    Grip { ex: -1; ey: -1; x: -frame.g / 2; y: -frame.g / 2; width: frame.g * 1.6; height: frame.g * 1.6 }
    Grip { ex: 1; ey: -1; x: frame.width - frame.g * 1.1; y: -frame.g / 2; width: frame.g * 1.6; height: frame.g * 1.6 }
    Grip { ex: -1; ey: 1; x: -frame.g / 2; y: frame.height - frame.g * 1.1; width: frame.g * 1.6; height: frame.g * 1.6 }
    Grip { ex: 1; ey: 1; x: frame.width - frame.g * 1.1; y: frame.height - frame.g * 1.1; width: frame.g * 1.6; height: frame.g * 1.6 }
}
