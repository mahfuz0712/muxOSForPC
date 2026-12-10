import QtQuick

// The official muxOS emblem (transparent, for dark backgrounds). Size 24..512; the best bitmap is chosen.
Image {
    id: root
    property int size: 64

    width: size
    height: size
    source: Qt.resolvedUrl("images/logo-" + (size <= 32 ? 64 : (size <= 64 ? 128 : 256)) + ".png")
    sourceSize: Qt.size(size * 2, size * 2)
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true
}
