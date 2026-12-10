import QtQuick

// Built-in MUX line icon, e.g. HudIcon { name: "lock"; size: 24 }
Image {
    id: root
    property string name
    property int size: 24

    width: size
    height: size
    source: name ? Qt.resolvedUrl("icons/" + name + ".svg") : ""
    sourceSize: Qt.size(size * 2, size * 2)
    fillMode: Image.PreserveAspectFit
    smooth: true
}
