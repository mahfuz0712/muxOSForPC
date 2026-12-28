import QtQuick

// One Quick Settings tile: icon, label, state line. Chamfered cyan border; filled when active.
FocusScope {
    id: tile

    property string icon
    property string label
    property string stateText
    property bool active: false
    property bool available: true      // false → dimmed, not clickable, shows "Unavailable"
    property bool hasChevron: false     // right-hand dropdown toggle (Wi-Fi / Bluetooth lists)
    property bool chevronOpen: false
    signal clicked()
    signal chevronClicked()

    implicitWidth: 180
    implicitHeight: 64
    activeFocusOnTab: available
    opacity: available ? 1.0 : 0.45

    Accessible.role: Accessible.CheckBox
    Accessible.name: label + ", " + stateText
    Accessible.checked: active

    HudFrame {
        anchors.fill: parent
        cut: 8
        glow: tile.active || tile.activeFocus
        borderColor: tile.activeFocus ? Theme.accent : (tile.active ? Theme.accent : Theme.accentDim)
        fillColor: press.pressed ? Theme.pressFill
                 : tile.active ? Theme.accentSoft
                 : hover.hovered ? Theme.hoverFill : "transparent"
    }

    HudIcon {
        id: ic
        name: tile.icon
        size: 30
        x: 14
        anchors.verticalCenter: parent.verticalCenter
    }
    Column {
        anchors.left: ic.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: tile.hasChevron ? 40 : 8
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            text: tile.label
            elide: Text.ElideRight
            color: Theme.accent
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontNormal
        }
        Text {
            width: parent.width
            text: tile.available ? tile.stateText : qsTr("Unavailable")
            elide: Text.ElideRight
            color: Theme.textDim
            font.family: Theme.uiFont
            font.pixelSize: Theme.fontSmall
        }
    }

    HoverHandler { id: hover; enabled: tile.available }
    MouseArea {
        id: press
        anchors.fill: parent
        enabled: tile.available
        cursorShape: Qt.PointingHandCursor
        onClicked: { tile.forceActiveFocus(); tile.clicked() }
    }
    Keys.onReturnPressed: if (available) clicked()
    Keys.onEnterPressed: if (available) clicked()
    Keys.onSpacePressed: if (available) clicked()

    // chevron: its own hit area on the right edge of the tile
    Item {
        visible: tile.hasChevron
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 38
        Rectangle { width: 1; height: parent.height - 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.accentDim }
        HudIcon {
            anchors.centerIn: parent
            name: "chevron-down"
            size: 20
            rotation: tile.chevronOpen ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 120 } }
        }
        Rectangle { anchors.fill: parent; color: cma.containsMouse ? Theme.hoverFill : "transparent" }
        MouseArea {
            id: cma
            anchors.fill: parent
            hoverEnabled: true
            enabled: tile.available
            cursorShape: Qt.PointingHandCursor
            onClicked: { tile.forceActiveFocus(); tile.chevronClicked() }
        }
        Accessible.role: Accessible.Button
        Accessible.name: tile.label + " list"
    }
}
