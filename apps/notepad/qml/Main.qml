import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import Mux

Window {
    id: win

    width: 920
    height: 640
    minimumWidth: 420
    minimumHeight: 300
    visible: true
    color: Theme.windowFill
    title: (modified ? "*" : "") + (filePath ? FileOps.baseName(filePath) : "Untitled") + " - Notepad"

    property string filePath: ""
    property bool modified: false
    property bool loading: false
    property real zoom: 1.0
    property bool wordWrap: false
    property bool lineNumbers: true
    property string openMenu: ""        // File | Edit | View | Help | ""
    property bool confirmClose: false
    property bool closeAfterSave: false

    // ---- file handling ------------------------------------------------------------------------
    function newFile() { loading = true; editor.text = ""; filePath = ""; modified = false; loading = false }
    function load(path) {
        loading = true
        editor.text = FileOps.readText(path)
        filePath = path
        modified = false
        loading = false
        editor.cursorPosition = 0
    }
    function save() {
        if (filePath === "") { saveAs(); return }
        if (FileOps.writeText(filePath, editor.text)) {
            modified = false
            if (closeAfterSave) Qt.quit()
        }
    }
    function saveAs() {
        picker.mode = "save"
        picker.show(filePath ? FileOps.parentPath(filePath) : FileOps.homePath(),
                    filePath ? FileOps.baseName(filePath) : "Untitled.txt")
    }
    function openFile() {
        picker.mode = "open"
        picker.show(filePath ? FileOps.parentPath(filePath) : FileOps.homePath(), "")
    }
    function requestQuit() {
        if (modified) confirmClose = true
        else Qt.quit()
    }
    onClosing: (close) => {
        if (modified) { close.accepted = false; confirmClose = true }
    }

    Component.onCompleted: {
        const a = Qt.application.arguments
        if (a.length > 1 && FileOps.exists(a[1]) && !FileOps.isDir(a[1]))
            load(a[1])
    }

    // ---- menus ----------------------------------------------------------------------------------
    readonly property var menus: ({
        "File": [
            { id: "new", text: "New", shortcut: "Ctrl+N" },
            { id: "open", text: "Open...", shortcut: "Ctrl+O" },
            { id: "save", text: "Save", shortcut: "Ctrl+S" },
            { id: "saveas", text: "Save As...", shortcut: "Ctrl+Shift+S" },
            { separator: true },
            { id: "quit", text: "Quit", shortcut: "Ctrl+Q" }
        ],
        "Edit": [
            { id: "undo", text: "Undo", shortcut: "Ctrl+Z", enabled: editor.canUndo },
            { id: "redo", text: "Redo", shortcut: "Ctrl+Y", enabled: editor.canRedo },
            { separator: true },
            { id: "cut", text: "Cut", shortcut: "Ctrl+X" },
            { id: "copy", text: "Copy", shortcut: "Ctrl+C" },
            { id: "paste", text: "Paste", shortcut: "Ctrl+V" },
            { id: "selectall", text: "Select All", shortcut: "Ctrl+A" }
        ],
        "View": [
            { id: "zoomin", text: "Zoom In", shortcut: "Ctrl++" },
            { id: "zoomout", text: "Zoom Out", shortcut: "Ctrl+-" },
            { id: "zoomreset", text: "Reset Zoom", shortcut: "Ctrl+0" },
            { separator: true },
            { id: "wrap", text: (win.wordWrap ? "✓ " : "") + "Word Wrap" },
            { id: "lines", text: (win.lineNumbers ? "✓ " : "") + "Line Numbers" }
        ],
        "Help": [
            { id: "about", text: "About Notepad" }
        ]
    })

    function runAction(id) {
        openMenu = ""
        switch (id) {
        case "new": newFile(); break
        case "open": openFile(); break
        case "save": save(); break
        case "saveas": saveAs(); break
        case "quit": requestQuit(); break
        case "undo": editor.undo(); break
        case "redo": editor.redo(); break
        case "cut": editor.cut(); break
        case "copy": editor.copy(); break
        case "paste": editor.paste(); break
        case "selectall": editor.selectAll(); break
        case "zoomin": zoom = Math.min(4, zoom + 0.1); break
        case "zoomout": zoom = Math.max(0.5, zoom - 0.1); break
        case "zoomreset": zoom = 1.0; break
        case "wrap": wordWrap = !wordWrap; break
        case "lines": lineNumbers = !lineNumbers; break
        case "about": aboutBox.visible = true; break
        }
        editor.forceActiveFocus()
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: win.runAction("new") }
    Shortcut { sequence: "Ctrl+O"; onActivated: win.runAction("open") }
    Shortcut { sequence: "Ctrl+S"; onActivated: win.runAction("save") }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: win.runAction("saveas") }
    Shortcut { sequence: "Ctrl+Q"; onActivated: win.runAction("quit") }
    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: win.runAction("zoomin") }
    Shortcut { sequence: "Ctrl+-"; onActivated: win.runAction("zoomout") }
    Shortcut { sequence: "Ctrl+0"; onActivated: win.runAction("zoomreset") }

    // ---- layout ---------------------------------------------------------------------------------
    HudFrame {
        id: frame
        anchors.fill: parent
        anchors.margins: 6
        cut: 12
        fillColor: "transparent"

        // menu bar
        Row {
            id: menuBar
            x: 12
            y: 8
            spacing: 4
            Repeater {
                model: ["File", "Edit", "View", "Help"]
                delegate: Rectangle {
                    required property string modelData
                    width: label.implicitWidth + 28
                    height: 32
                    color: win.openMenu === modelData ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: modelData
                        color: Theme.accent
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.fontNormal
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: win.openMenu = (win.openMenu === modelData ? "" : modelData)
                        onEntered: if (win.openMenu !== "") win.openMenu = modelData
                    }
                }
            }
        }
        HudSeparator { x: 8; y: 46; width: parent.width - 16 }

        // editor
        Flickable {
            id: flick
            x: 10
            y: 52
            width: parent.width - 20
            height: parent.height - 52 - 44
            clip: true
            contentWidth: Math.max(width, editorRow.width)
            contentHeight: Math.max(height, editorRow.height)
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: HudScrollBar {}
            ScrollBar.horizontal: HudScrollBar {}

            function ensureVisible(r) {
                if (contentX >= r.x) contentX = r.x
                else if (contentX + width <= r.x + r.width) contentX = r.x + r.width - width
                if (contentY >= r.y) contentY = r.y
                else if (contentY + height <= r.y + r.height) contentY = r.y + r.height - height
            }

            Row {
                id: editorRow
                spacing: 8

                Text {
                    id: gutter
                    visible: win.lineNumbers && !win.wordWrap
                    width: visible ? implicitWidth + 8 : 0
                    horizontalAlignment: Text.AlignRight
                    color: Theme.textDim
                    font.family: Theme.monoFont
                    font.pixelSize: 15 * win.zoom
                    text: {
                        let s = ""
                        const n = Math.max(1, editor.lineCount)
                        for (let i = 1; i <= n; i++) s += i + (i < n ? "\n" : "")
                        return s
                    }
                }

                TextEdit {
                    id: editor
                    width: win.wordWrap ? flick.width - (gutter.visible ? gutter.width + 8 : 0) - 8 : Math.max(implicitWidth, flick.width - gutter.width - 16)
                    height: Math.max(implicitHeight, flick.height)
                    color: Theme.accent
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.bg
                    font.family: Theme.monoFont
                    font.pixelSize: 15 * win.zoom
                    wrapMode: win.wordWrap ? TextEdit.Wrap : TextEdit.NoWrap
                    textFormat: TextEdit.PlainText
                    persistentSelection: true
                    focus: true
                    tabStopDistance: 4 * (15 * win.zoom) * 0.6
                    onTextChanged: if (!win.loading) win.modified = true
                    onCursorRectangleChanged: flick.ensureVisible(Qt.rect(editor.x + cursorRectangle.x, cursorRectangle.y,
                                                                          cursorRectangle.width, cursorRectangle.height))
                    cursorDelegate: Rectangle { width: 2; color: Theme.accent }
                }
            }
        }

        HudSeparator { x: 8; y: parent.height - 44; width: parent.width - 16 }

        // status bar
        readonly property var pos: {
            const before = editor.getText(0, editor.cursorPosition)
            const nl = before.lastIndexOf("\n")
            let lines = 1
            for (let i = 0; i < before.length; i++) if (before.charAt(i) === "\n") lines++
            return { line: lines, col: before.length - nl }
        }
        Row {
            x: 16
            y: parent.height - 34
            spacing: 22
            Text { text: "Ln " + frame.pos.line + ", Col " + frame.pos.col; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal - 2 }
            HudSeparator { vertical: true; height: 18 }
            Text { text: Math.round(win.zoom * 100) + "%"; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal - 2 }
            HudSeparator { vertical: true; height: 18 }
            Text { text: "UTF-8"; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal - 2 }
        }
    }

    // ---- dropdown menu --------------------------------------------------------------------------
    MouseArea {
        anchors.fill: parent
        visible: win.openMenu !== ""
        onClicked: win.openMenu = ""
        z: 50
    }
    HudMenu {
        id: dropdown
        z: 51
        visible: win.openMenu !== ""
        x: {
            const names = ["File", "Edit", "View", "Help"]
            let px = 18
            for (let i = 0; i < names.indexOf(win.openMenu); i++) px += 28 + names[i].length * 9 + 4
            return px
        }
        y: 46
        model: win.openMenu !== "" ? win.menus[win.openMenu] : []
        onTriggered: (e) => win.runAction(e.id)
    }

    FilePicker {
        id: picker
        nameFilters: ["*"]
        onAccepted: (path) => {
            if (mode === "open") win.load(path)
            else {
                win.filePath = path
                win.save()
            }
        }
    }

    // ---- confirm / about ------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: win.confirmClose
        z: 200
        MouseArea { anchors.fill: parent }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.7) }
        HudFrame {
            anchors.centerIn: parent
            width: 420
            height: 170
            fillColor: Theme.panelFill
            Text {
                x: 22; y: 22
                width: parent.width - 44
                wrapMode: Text.WordWrap
                text: "Save changes to " + (win.filePath ? FileOps.baseName(win.filePath) : "Untitled") + " before closing?"
                color: Theme.accent
                font.family: Theme.uiFont
                font.pixelSize: Theme.fontNormal + 1
            }
            Row {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 18
                spacing: 8
                HudButton { text: "Cancel"; onClicked: win.confirmClose = false }
                HudButton { text: "Discard"; danger: true; onClicked: { win.modified = false; Qt.quit() } }
                HudButton { text: "Save"; primary: true; onClicked: { win.confirmClose = false; win.closeAfterSave = true; win.save() } }
            }
        }
    }

    Item {
        id: aboutBox
        anchors.fill: parent
        visible: false
        z: 200
        MouseArea { anchors.fill: parent; onClicked: aboutBox.visible = false }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.7) }
        HudFrame {
            anchors.centerIn: parent
            width: 380
            height: 170
            fillColor: Theme.panelFill
            Column {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "Notepad"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "muxOS plain text editor"; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Version " + Qt.application.version; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal - 2; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
}
