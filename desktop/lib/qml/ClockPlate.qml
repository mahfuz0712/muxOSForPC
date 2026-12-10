import QtQuick

// Big hexagonal clock used on the lock screen. `unit` scales everything (1.0 = 1672x941 design).
Item {
    id: root

    property real unit: 1.0
    property date now: new Date()

    implicitWidth: 780 * unit
    implicitHeight: 220 * unit

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    HudFrame {
        id: plate
        width: parent.width
        height: 175 * root.unit
        cut: 36 * root.unit
        cutBL: 36 * root.unit
        cutBR: 36 * root.unit

        Row {
            anchors.centerIn: parent
            spacing: 14 * root.unit
            Text {
                id: timeText
                text: Qt.formatTime(root.now, "h:mm")
                color: Theme.accent
                font.family: Theme.displayFont
                font.pixelSize: 128 * root.unit
                font.weight: Font.Medium
            }
            Text {
                text: Qt.formatTime(root.now, "AP")
                color: Theme.accent
                font.family: Theme.displayFont
                font.pixelSize: 36 * root.unit
                anchors.baseline: timeText.baseline
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: plate.bottom
        anchors.topMargin: -12 * root.unit
        text: Qt.formatDate(root.now, "ddd, MMM d, yyyy")
        color: Theme.accent
        font.family: Theme.uiFont
        font.pixelSize: 28 * root.unit
    }
}
