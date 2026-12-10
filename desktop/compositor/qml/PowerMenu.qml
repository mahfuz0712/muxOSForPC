import QtQuick
import Mux

Item {
    id: menu

    signal closeRequested()
    anchors.fill: parent

    MouseArea { anchors.fill: parent; onClicked: menu.closeRequested() }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.6) }

    HudFrame {
        anchors.centerIn: parent
        width: 340
        height: col.implicitHeight + 70
        cut: 14
        fillColor: Theme.panelFill

        MouseArea { anchors.fill: parent }

        Text {
            x: 24
            y: 18
            text: "Power"
            color: Theme.accent
            font.family: Theme.displayFont
            font.pixelSize: Theme.fontLarge
        }

        Column {
            id: col
            x: 24
            y: 62
            width: parent.width - 48
            spacing: 10
            HudButton { width: parent.width; text: "Lock"; iconName: "lock"; onClicked: { menu.closeRequested(); SessionActions.lock() } }
            HudButton { width: parent.width; text: "Suspend"; iconName: "moon"; onClicked: { menu.closeRequested(); SessionActions.suspend() } }
            HudButton { width: parent.width; text: "Log out"; iconName: "user"; onClicked: SessionActions.logout() }
            HudButton { width: parent.width; text: "Restart"; iconName: "refresh"; onClicked: SessionActions.reboot() }
            HudButton { width: parent.width; text: "Shut down"; iconName: "power"; danger: true; onClicked: SessionActions.poweroff() }
        }
    }
}
