import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import Qt.labs.folderlistmodel
import Mux

Window {
    id: win

    width: 1040
    height: 680
    minimumWidth: 560
    minimumHeight: 360
    visible: true
    color: Theme.windowFill
    title: FileOps.baseName(currentPath) !== "" ? FileOps.baseName(currentPath) : "Computer"

    property string currentPath: FileOps.homePath()
    property var backStack: []
    property var forwardStack: []
    property bool showHidden: false
    property bool listMode: false
    property string selectedPath: ""
    property bool selectedIsDir: false
    property string renameTarget: ""
    property string newKind: ""        // "folder" or "file" while the name prompt is open for a new item
    readonly property bool promptOpen: renameTarget !== "" || newKind !== ""
    function closePrompt() { renameTarget = ""; newKind = "" }
    function askNew(kind) {
        renameTarget = ""
        newKind = kind
        renameField.text = kind === "folder" ? "New Folder" : "New Document.txt"
        renameField.forceActiveFocus()
        renameField.selectAll()
    }
    property point menuPos: Qt.point(0, 0)
    property bool menuOpen: false

    function navigate(path, record) {
        if (!FileOps.isDir(path)) return
        if (record !== false && currentPath !== "") {
            backStack.push(currentPath)
            forwardStack = []
        }
        currentPath = path
        selectedPath = ""
    }
    function goBack() {
        if (backStack.length === 0) return
        forwardStack.push(currentPath)
        currentPath = backStack.pop()
        selectedPath = ""
    }
    function goForward() {
        if (forwardStack.length === 0) return
        backStack.push(currentPath)
        currentPath = forwardStack.pop()
        selectedPath = ""
    }
    function goUp() {
        if (currentPath !== "/") navigate(FileOps.parentPath(currentPath))
    }
    function openItem(path, isDir) {
        if (isDir) navigate(path)
        else FileOps.openExternally(path)
    }
    function placeList() {
        const home = FileOps.homePath()
        const defs = [
            { label: "Home", icon: "home", path: home },
            { label: "Desktop", icon: "display", path: FileOps.desktopPath() },
            { label: "Documents", icon: "document", path: home + "/Documents" },
            { label: "Downloads", icon: "arrow-right", path: home + "/Downloads" },
            { label: "Pictures", icon: "palette", path: home + "/Pictures" },
            { label: "Music", icon: "sound", path: home + "/Music" },
            { label: "Videos", icon: "play", path: home + "/Videos" },
            { label: "Trash", icon: "trash", path: FileOps.trashPath() },
            { label: "Computer", icon: "computer", path: "/" }
        ]
        return defs.filter(d => FileOps.exists(d.path))
    }
    function isImage(name) {
        return /\.(png|jpe?g|gif|bmp|webp|svg)$/i.test(name)
    }
    function selection() { return selectedPath !== "" ? [selectedPath] : [] }
    function runAction(id) {
        menuOpen = false
        switch (id) {
        case "open": if (selectedPath !== "") openItem(selectedPath, selectedIsDir); break
        case "terminal": ProcessLauncher.openTerminal(selectedIsDir && selectedPath !== "" ? selectedPath : currentPath); break
        case "copy": FileOps.copy(selection()); break
        case "cut": FileOps.cut(selection()); break
        case "paste": FileOps.paste(currentPath); break
        case "rename": if (selectedPath !== "") { renameTarget = selectedPath; renameField.text = FileOps.baseName(selectedPath); renameField.forceActiveFocus(); renameField.selectAll() } break
        case "trash": if (selectedPath !== "") { FileOps.moveToTrash(selectedPath); selectedPath = "" } break
        case "newfolder": askNew("folder"); break
        case "newfile": askNew("file"); break
        }
    }
    readonly property var contextModel: [
        { id: "open", text: "Open", icon: "folder", enabled: selectedPath !== "" },
        { id: "terminal", text: "Open in Terminal", icon: "terminal" },
        { separator: true },
        { id: "copy", text: "Copy", icon: "paste", shortcut: "Ctrl+C", enabled: selectedPath !== "" },
        { id: "cut", text: "Cut", icon: "close", shortcut: "Ctrl+X", enabled: selectedPath !== "" },
        { id: "paste", text: "Paste", icon: "paste", shortcut: "Ctrl+V", enabled: FileOps.hasClipboard },
        { separator: true },
        { id: "rename", text: "Rename", icon: "document", shortcut: "F2", enabled: selectedPath !== "" },
        { id: "trash", text: "Move to Trash", icon: "trash", shortcut: "Del", enabled: selectedPath !== "" },
        { separator: true },
        { id: "newfolder", text: "New Folder", icon: "plus" },
        { id: "newfile", text: "New Text Document", icon: "file" }
    ]

    Component.onCompleted: {
        const a = Qt.application.arguments
        if (a.length > 1 && FileOps.isDir(a[1]))
            currentPath = a[1]
    }

    Shortcut { sequence: "Alt+Left"; onActivated: win.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: win.goForward() }
    Shortcut { sequence: "Alt+Up"; onActivated: win.goUp() }
    Shortcut { sequence: "Backspace"; enabled: !win.promptOpen && !pathField.activeFocus; onActivated: win.goUp() }
    Shortcut { sequence: "Ctrl+H"; onActivated: win.showHidden = !win.showHidden }
    Shortcut { sequence: "Ctrl+C"; enabled: !win.promptOpen && !pathField.activeFocus; onActivated: win.runAction("copy") }
    Shortcut { sequence: "Ctrl+X"; enabled: !win.promptOpen && !pathField.activeFocus; onActivated: win.runAction("cut") }
    Shortcut { sequence: "Ctrl+V"; enabled: !win.promptOpen && !pathField.activeFocus; onActivated: win.runAction("paste") }
    Shortcut { sequence: "F2"; onActivated: win.runAction("rename") }
    Shortcut { sequence: "Delete"; enabled: !win.promptOpen && !pathField.activeFocus; onActivated: win.runAction("trash") }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: win.runAction("newfolder") }
    Shortcut { sequence: "Ctrl+L"; onActivated: { pathField.forceActiveFocus(); pathField.selectAll() } }

    FolderListModel {
        id: dirModel
        folder: FileOps.pathToUrl(win.currentPath)
        showHidden: win.showHidden
        showDirsFirst: true
        showDotAndDotDot: false
        sortField: FolderListModel.Name
    }

    HudFrame {
        anchors.fill: parent
        anchors.margins: 6
        cut: 12
        fillColor: "transparent"

        // ---- toolbar ----------------------------------------------------------------------------
        Row {
            id: toolbar
            x: 12
            y: 10
            spacing: 6
            height: 44
            HudButton { width: 44; height: 44; iconName: "arrow-left"; enabled: win.backStack.length > 0; onClicked: win.goBack() }
            HudButton { width: 44; height: 44; iconName: "arrow-right"; enabled: win.forwardStack.length > 0; onClicked: win.goForward() }
            HudButton { width: 44; height: 44; iconName: "arrow-up"; enabled: win.currentPath !== "/"; onClicked: win.goUp() }
            HudTextField {
                id: pathField
                width: Math.max(160, parent.parent.width - 12 * 2 - 3 * 50 - 3 * 50 - 6 * 6)
                height: 44
                text: win.currentPath
                onAccepted: { win.navigate(text); forceActiveFocus() ; win.forceActiveFocus() }
                Connections { target: win; function onCurrentPathChanged() { pathField.text = win.currentPath } }
            }
            HudButton { width: 44; height: 44; iconName: win.listMode ? "apps" : "multitask"; onClicked: win.listMode = !win.listMode }
            HudButton { width: 44; height: 44; iconName: "refresh"; onClicked: { const p = win.currentPath; win.currentPath = ""; win.currentPath = p } }
            HudButton { width: 44; height: 44; iconName: "plus"; onClicked: win.runAction("newfolder") }
        }

        HudSeparator { x: 8; y: 62; width: parent.width - 16 }

        // ---- places -----------------------------------------------------------------------------
        Column {
            id: places
            x: 12
            y: 74
            width: 190
            spacing: 2
            Repeater {
                model: win.placeList()
                delegate: Rectangle {
                    required property var modelData
                    width: places.width
                    height: 40
                    color: win.currentPath === modelData.path ? Theme.accentSoft : (pma.containsMouse ? Theme.hoverFill : "transparent")
                    Row {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        HudIcon { name: modelData.icon; size: 22 }
                        Text { text: modelData.label; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: win.navigate(modelData.path) }
                }
            }
        }
        HudSeparator { vertical: true; x: 214; y: 72; height: parent.height - 72 - 52 }

        // ---- content ----------------------------------------------------------------------------
        GridView {
            id: view
            x: 226
            y: 72
            width: parent.width - 226 - 12
            height: parent.height - 72 - 52
            clip: true
            model: dirModel
            cellWidth: win.listMode ? width : 124
            cellHeight: win.listMode ? 40 : 116
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: HudScrollBar {}

            MouseArea {
                anchors.fill: parent
                z: -1
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: (m) => {
                    win.selectedPath = ""
                    if (m.button === Qt.RightButton) {
                        win.menuPos = mapToItem(win.contentItem, m.x, m.y)
                        win.menuOpen = true
                    } else win.menuOpen = false
                }
            }

            delegate: Item {
                id: cell
                required property string fileName
                required property string filePath
                required property url fileUrl
                required property bool fileIsDir
                width: view.cellWidth
                height: view.cellHeight
                readonly property bool selected: win.selectedPath === filePath

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    color: cell.selected ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
                    border.color: cell.selected ? Theme.accent : "transparent"
                }

                Loader {
                    anchors.fill: parent
                    sourceComponent: win.listMode ? rowLayout : tileLayout
                }
                Component {
                    id: tileLayout
                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Item {
                            width: 56; height: 56
                            anchors.horizontalCenter: parent.horizontalCenter
                            HudIcon { visible: !(win.isImage(cell.fileName) && !cell.fileIsDir); name: cell.fileIsDir ? "folder" : "file"; size: 52; anchors.centerIn: parent }
                            Image {
                                visible: win.isImage(cell.fileName) && !cell.fileIsDir
                                anchors.fill: parent
                                source: visible ? cell.fileUrl : ""
                                sourceSize: Qt.size(112, 112)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }
                        }
                        Text {
                            width: 112
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideMiddle
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 2
                            text: cell.fileName
                            color: Theme.accent
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.fontNormal - 2
                        }
                    }
                }
                Component {
                    id: rowLayout
                    Row {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        HudIcon { name: cell.fileIsDir ? "folder" : "file"; size: 22 }
                        Text { text: cell.fileName; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; anchors.verticalCenter: parent.verticalCenter }
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onPressed: (m) => {
                        win.selectedPath = cell.filePath
                        win.selectedIsDir = cell.fileIsDir
                        if (m.button === Qt.RightButton) {
                            win.menuPos = mapToItem(win.contentItem, m.x, m.y)
                            win.menuOpen = true
                        } else win.menuOpen = false
                    }
                    onDoubleClicked: (m) => { if (m.button === Qt.LeftButton) win.openItem(cell.filePath, cell.fileIsDir) }
                }
            }
        }

        // ---- status bar -------------------------------------------------------------------------
        HudSeparator { x: 8; y: parent.height - 44; width: parent.width - 16 }
        Text {
            x: 16
            y: parent.height - 34
            color: Theme.accent
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal - 2
            text: dirModel.count + " items" + (win.selectedPath !== "" ? "   |   " + FileOps.baseName(win.selectedPath) : "")
                  + (win.showHidden ? "   |   hidden files shown" : "")
        }
    }

    // ---- context menu -------------------------------------------------------------------------
    MouseArea { anchors.fill: parent; visible: win.menuOpen; z: 90; onClicked: win.menuOpen = false }
    HudMenu {
        z: 91
        visible: win.menuOpen
        x: Math.min(win.menuPos.x, win.width - width - 8)
        y: Math.min(win.menuPos.y, win.height - height - 8)
        model: win.contextModel
        onTriggered: (e) => win.runAction(e.id)
    }

    // ---- rename -------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: win.promptOpen
        z: 100
        MouseArea { anchors.fill: parent }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.7) }
        HudFrame {
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 440)
            height: 170
            fillColor: Theme.panelFill
            Text { x: 22; y: 18; text: win.newKind === "folder" ? "New folder" : (win.newKind === "file" ? "New text document" : "Rename"); color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
            HudTextField {
                id: renameField
                x: 22; y: 58
                width: parent.width - 44
                onAccepted: okRename.clicked()
                Keys.onEscapePressed: win.closePrompt()
            }
            Row {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 18
                spacing: 8
                HudButton { text: "Cancel"; onClicked: win.closePrompt() }
                HudButton {
                    id: okRename
                    text: win.newKind !== "" ? "Create" : "Rename"
                    primary: true
                    onClicked: {
                        const n = renameField.text.trim()
                        if (n === "") return
                        if (win.newKind === "folder") FileOps.createFolder(win.currentPath, n)
                        else if (win.newKind === "file") FileOps.createTextFile(win.currentPath, n)
                        else FileOps.rename(win.renameTarget, n)
                        win.closePrompt()
                        win.selectedPath = ""
                    }
                }
            }
        }
    }
}
