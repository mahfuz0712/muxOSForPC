import QtQuick

// One row of a HudMenu. `entry` is {text, icon, shortcut, enabled, separator, submenu: [...]}.
Item {
    id: item

    required property var entry
    signal triggered(var entry)
    signal dismissed()

    readonly property bool isSeparator: entry.separator === true
    readonly property bool hasSubmenu: entry.submenu !== undefined && entry.submenu.length > 0
    readonly property bool itemEnabled: entry.enabled !== false

    width: parent ? parent.width : 240
    height: isSeparator ? 9 : 40

    HudSeparator {
        visible: item.isSeparator
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
    }

    Rectangle {
        visible: !item.isSeparator
        anchors.fill: parent
        color: area.containsMouse && item.itemEnabled ? Theme.hoverFill : "transparent"
    }

    Row {
        visible: !item.isSeparator
        anchors.verticalCenter: parent.verticalCenter
        x: 8
        spacing: 12
        opacity: item.itemEnabled ? 1.0 : 0.4
        HudIcon {
            name: item.entry.icon || ""
            visible: name !== ""
            size: 20
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: item.entry.text || ""
            color: Theme.accent
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal - 1
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Text {
        visible: !item.isSeparator && !item.hasSubmenu && (item.entry.shortcut || "") !== ""
        text: item.entry.shortcut || ""
        color: Theme.textDim
        font.family: Theme.uiFont
        font.pixelSize: Theme.fontNormal - 2
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
    }

    HudIcon {
        visible: item.hasSubmenu
        name: "chevron-right"
        size: 18
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
    }

    MouseArea {
        id: area
        visible: !item.isSeparator
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            if (!item.itemEnabled || item.hasSubmenu)
                return
            item.triggered(item.entry)
        }
    }

    // Submenu opens to the right while the row (or the submenu itself) is hovered.
    Loader {
        id: sub
        active: item.hasSubmenu && (area.containsMouse || (sub.item && sub.item.hovered))
        x: item.width - 4
        y: -8
        z: 10
        source: "HudMenu.qml"
        onLoaded: {
            sub.item.model = item.entry.submenu
            sub.item.triggered.connect(function (e) { item.triggered(e) })
        }
    }
}
