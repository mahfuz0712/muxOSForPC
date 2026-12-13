import QtQuick
import QtQuick.Shapes
import Mux

// Default MUX lock / login screen. This file is also the reference for custom themes:
// see docs/lockscreen-themes.md. Everything a theme needs is `import Mux`:
//   LockSession  - userName, fullName, avatarUrl, users, busy, authenticate(), signals succeeded()/failed()
//   SystemStatus, SessionActions, Theme and the Hud* components.
Item {
    id: root

    // Layout is designed at 1672x941 and scaled.
    readonly property real u: Math.max(0.45, Math.min(width / 1672, height / 941))

    function submit() {
        if (field.text.length > 0)
            LockSession.authenticate(field.text)
    }

    Component.onCompleted: field.forceActiveFocus()

    Rectangle { anchors.fill: parent; color: Theme.bg }

    // ---- top HUD bar ------------------------------------------------------------------------
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, Theme.glowAlpha)
            strokeWidth: Theme.glowStrength > 0 ? 7 : 0
            fillColor: "transparent"
            PathPolyline { path: root.topLine }
        }
        ShapePath {
            strokeColor: Theme.accent
            strokeWidth: 1.5
            fillColor: "transparent"
            PathPolyline { path: root.topLine }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: Theme.accent
            startX: 24 * root.u; startY: 22 * root.u
            PathLine { x: 52 * root.u; y: 22 * root.u }
            PathLine { x: 24 * root.u; y: 52 * root.u }
            PathLine { x: 24 * root.u; y: 22 * root.u }
        }
    }
    readonly property var topLine: [
        Qt.point(24 * u, 22 * u),
        Qt.point(232 * u, 22 * u),
        Qt.point(250 * u, 40 * u),
        Qt.point(width - 400 * u, 40 * u)
    ]

    StatusCluster {
        anchors.right: parent.right
        anchors.rightMargin: 24 * root.u
        y: 18 * root.u
        scale: Math.max(0.8, root.u)
        transformOrigin: Item.TopRight
        showVolume: false
        hasBattery: SystemStatus.hasBattery
        batteryPercent: SystemStatus.batteryPercent
        charging: SystemStatus.charging
        networkUp: SystemStatus.networkUp
        wifi: SystemStatus.wifi
    }

    // ---- clock --------------------------------------------------------------------------------
    ClockPlate {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 160 * root.u
        unit: root.u
    }

    // ---- avatar + user ------------------------------------------------------------------------
    Rectangle {
        y: 500 * root.u
        x: parent.width / 2 - 300 * root.u
        width: 215 * root.u
        height: 1.5
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: Theme.accent }
        }
    }
    Rectangle {
        y: 500 * root.u
        x: parent.width / 2 + 82 * root.u
        width: 215 * root.u
        height: 1.5
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Theme.accent }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    AvatarFrame {
        id: avatar
        anchors.horizontalCenter: parent.horizontalCenter
        y: 415 * root.u
        size: 136 * root.u
        source: LockSession.avatarUrl
    }

    Text {
        id: nameText
        anchors.horizontalCenter: parent.horizontalCenter
        y: 556 * root.u
        text: LockSession.fullName
        color: Theme.accent
        font.family: Theme.uiFont
        font.pixelSize: 30 * root.u
        font.weight: Font.Medium

        MouseArea {
            enabled: LockSession.users.length > 1
            anchors.fill: parent
            anchors.margins: -10
            cursorShape: Qt.PointingHandCursor
            onClicked: LockSession.cycleUser()
        }
    }
    Text {
        visible: LockSession.users.length > 1
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: nameText.bottom
        text: "click name to switch user"
        color: Theme.textDim
        font.family: Theme.uiFont
        font.pixelSize: 12 * root.u + 2
    }

    // ---- password -----------------------------------------------------------------------------
    HudTextField {
        id: field
        anchors.horizontalCenter: parent.horizontalCenter
        y: 618 * root.u
        width: 582 * root.u
        echoMode: TextInput.Password
        passwordCharacter: "•"
        placeholderText: "Enter password..."
        iconName: "lock"
        showAction: true
        enabled: !LockSession.busy
        font.pixelSize: Math.max(15, 21 * root.u)
        onAccepted: root.submit()
        onActionTriggered: root.submit()
        Keys.onEscapePressed: text = ""

        transform: Translate { id: shake }
    }

    Text {
        id: errorText
        anchors.horizontalCenter: parent.horizontalCenter
        y: field.y + field.height + 14 * root.u
        color: Theme.danger
        font.family: Theme.uiFont
        font.pixelSize: Math.max(13, 18 * root.u)
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shake; property: "x"; to: -14; duration: 50 }
        NumberAnimation { target: shake; property: "x"; to: 14; duration: 90 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 50 }
    }

    Connections {
        target: LockSession
        function onFailed(message) {
            errorText.text = message
            field.text = ""
            shakeAnim.start()
            field.forceActiveFocus()
        }
        function onSucceeded() {
            field.text = ""
            errorText.text = ""
        }
    }

    // ---- power buttons (login screen only) -------------------------------------------------
    Row {
        visible: LockSession.greeterMode
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28 * root.u
        spacing: 12
        HudButton { text: "Restart"; iconName: "refresh"; onClicked: SessionActions.reboot() }
        HudButton { text: "Shut down"; iconName: "power"; danger: true; onClicked: SessionActions.poweroff() }
    }
}
