import QtQuick
import Qt.labs.folderlistmodel
import Mux

// MUX file / folder chooser. Place it in a window's root item; call show().
Item {
    id: picker

    property string mode: "open"            // open | save | folder
    property string title: mode === "save" ? "Save As" : mode === "folder" ? "Choose Folder" : "Open File"
    property var nameFilters: ["*"]
    property string currentDir: ""

    signal accepted(string path)
    signal rejected()

    anchors.fill: parent
    visible: false
    z: 1000

    readonly property url folderUrl: FileOps.pathToUrl(currentDir)

    function show(dir, suggestedName) {
        currentDir = dir && dir.length > 0 ? dir : FileOps.homePath()
        nameField.text = suggestedName || ""
        visible = true
        nameField.forceActiveFocus()
    }
    function close() { visible = false }
    function _targetPath() {
        if (mode === "folder")
            return currentDir
        return currentDir + (currentDir.endsWith("/") ? "" : "/") + nameField.text
    }
    function _accept() {
        if (mode !== "folder" && nameField.text.length === 0)
            return
        const p = _targetPath()
        close()
        accepted(p)
    }

    MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: {} }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.7) }

    HudFrame {
        id: box
        width: Math.min(picker.width - 40, 680)
        height: Math.min(picker.height - 40, 480)
        anchors.centerIn: parent
        fillColor: Theme.panelFill

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10

            Text {
                text: picker.title
                color: Theme.accent
                font.family: Theme.displayFont
                font.pixelSize: Theme.fontLarge
            }

            Row {
                spacing: 8
                width: parent.width
                HudButton {
                    iconName: "arrow-up"
                    width: 48
                    onClicked: picker.currentDir = FileOps.parentPath(picker.currentDir)
                }
                HudTextField {
                    id: pathField
                    width: parent.width - 56
                    text: picker.currentDir
                    onAccepted: if (FileOps.isDir(text)) picker.currentDir = text
                }
            }

            Rectangle {
                width: parent.width
                height: parent.height - 190
                color: Theme.fieldFill
                border.color: Theme.accentDim
                clip: true

                ListView {
                    id: list
                    anchors.fill: parent
                    anchors.margins: 1
                    model: FolderListModel {
                        folder: picker.folderUrl
                        showDirsFirst: true
                        showFiles: picker.mode !== "folder"
                        nameFilters: picker.nameFilters
                        showDotAndDotDot: false
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        required property string fileName
                        required property string filePath
                        required property bool fileIsDir
                        width: ListView.view.width
                        height: 36
                        color: ma.containsMouse ? Theme.hoverFill : "transparent"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 10
                            spacing: 10
                            HudIcon { name: fileIsDir ? "folder" : "file"; size: 20 }
                            Text {
                                text: fileName
                                color: Theme.accent
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.fontNormal - 1
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: if (!fileIsDir) nameField.text = fileName
                            onDoubleClicked: {
                                if (fileIsDir) {
                                    picker.currentDir = filePath
                                } else {
                                    nameField.text = fileName
                                    if (picker.mode === "open") picker._accept()
                                }
                            }
                        }
                    }
                }
            }

            HudTextField {
                id: nameField
                visible: picker.mode !== "folder"
                width: parent.width
                placeholderText: "File name"
                onAccepted: picker._accept()
            }

            Row {
                spacing: 10
                anchors.right: parent.right
                HudButton { text: "Cancel"; onClicked: { picker.close(); picker.rejected() } }
                HudButton {
                    primary: true
                    text: picker.mode === "save" ? "Save" : picker.mode === "folder" ? "Choose" : "Open"
                    onClicked: picker._accept()
                }
            }
        }
    }

    Keys.onEscapePressed: { picker.close(); picker.rejected() }
}
