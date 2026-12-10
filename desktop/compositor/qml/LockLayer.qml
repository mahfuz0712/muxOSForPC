import QtQuick
import Mux

// Full-screen lock overlay. Loads the user's lock screen theme; any failure falls back to "default".
Item {
    id: layer

    property bool active: false
    visible: active
    focus: active

    // swallow all pointer input while locked
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onWheel: (w) => w.accepted = true
    }
    Rectangle { anchors.fill: parent; color: Theme.bg }

    Loader {
        id: loader
        anchors.fill: parent
        active: layer.active
        source: LockThemes.currentUrl
        onStatusChanged: {
            if (status === Loader.Error && source !== LockThemes.defaultUrl) {
                console.warn("Lock screen theme failed to load, using the default theme")
                source = LockThemes.defaultUrl
            }
        }
    }
}
