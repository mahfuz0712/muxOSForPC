import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8

    readonly property string defaultPinned: "files,terminal,browser,store,settings"
    readonly property var builtinNames: ({ files: "Files", terminal: "Terminal", browser: "Web Browser",
                                           store: "zApps Store", settings: "Settings", camera: "Camera" })
    property var pinned: []
    property string search: ""

    function load() { pinned = String(Config.value("dock", "pinned", defaultPinned)).split(",").map(x => x.trim()).filter(x => x !== "") }
    function save(list) { Config.setValue("dock", "pinned", list.join(",")) }
    function nameOf(key) {
        if (builtinNames[key]) return builtinNames[key]
        const e = apps.entryFor(key)
        return e.name ? e.name : key
    }
    function move(i, d) {
        const l = pinned.slice(); const j = i + d
        if (j < 0 || j >= l.length) return
        const t = l[i]; l[i] = l[j]; l[j] = t
        save(l)
    }
    Component.onCompleted: load()
    Connections { target: Config; function onChanged() { page.load() } }
    DesktopEntryModel { id: apps; search: page.search }

    Text { text: "Dock"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Pinned apps stay in the dock. Running and minimized apps appear next to them. You can also right-click a dock icon to pin or unpin it."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
    }

    Text { text: "Pinned"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 6 }
    Repeater {
        model: page.pinned
        delegate: SettingRow {
            required property string modelData
            required property int index
            title: page.nameOf(modelData)
            Row {
                spacing: 8
                HudButton { text: "▲"; enabled: index > 0; onClicked: page.move(index, -1) }
                HudButton { text: "▼"; enabled: index < page.pinned.length - 1; onClicked: page.move(index, 1) }
                HudButton { text: "Remove"; iconName: "trash"; onClicked: page.save(page.pinned.filter(x => x !== modelData)) }
            }
        }
    }
    Text { visible: page.pinned.length === 0; text: "Nothing is pinned."; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
    HudButton { text: "Restore defaults"; iconName: "refresh"; onClicked: page.save(page.defaultPinned.split(",")) }

    Text { text: "Add an app"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 10 }
    HudTextField { Layout.fillWidth: true; iconName: "search"; placeholderText: "Search apps"; onTextChanged: page.search = text }
    Repeater {
        model: page.search === "" ? null : apps
        delegate: Rectangle {
            id: arow
            required property string name
            required property string icon
            required property string desktopId
            Layout.fillWidth: true
            implicitHeight: 44
            visible: index < 8 && page.pinned.indexOf(desktopId) < 0
            required property int index
            color: ma.containsMouse ? Theme.hoverFill : "transparent"
            border.color: Theme.accentDim
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                Image { Layout.preferredWidth: 26; Layout.preferredHeight: 26; sourceSize: Qt.size(52, 52); source: "image://icon/" + arow.icon }
                Text { Layout.fillWidth: true; text: arow.name; elide: Text.ElideRight; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
                Text { text: "Pin"; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: page.save(page.pinned.concat([arow.desktopId])) }
        }
    }
}
