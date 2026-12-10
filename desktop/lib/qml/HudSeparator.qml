import QtQuick

Rectangle {
    property bool vertical: false
    implicitWidth: vertical ? 1 : 100
    implicitHeight: vertical ? 24 : 1
    color: Theme.accentDim
    opacity: 0.8
}
