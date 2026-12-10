pragma Singleton
import QtQuick

// MUX design language tokens. Everything visual in muxOS reads from here.
QtObject {
    readonly property color bg: "#000000"
    readonly property color accent: "#00D9F5"
    readonly property color accentDim: "#0a8fa6"
    readonly property color accentSoft: Qt.rgba(0, 0.85, 0.96, 0.16)
    readonly property color hoverFill: Qt.rgba(0, 0.85, 0.96, 0.10)
    readonly property color panelFill: "#03090d"
    readonly property color fieldFill: "#02090c"
    readonly property color menuFill: "#03090d"
    readonly property color textDim: "#4db3c4"
    readonly property color danger: "#ff5370"
    readonly property color success: "#00e676"

    // Orbitron is optional (fetched by scripts/fetch-fonts.sh); fontconfig falls back to Roboto.
    readonly property string displayFont: "Orbitron"
    readonly property string uiFont: "Roboto"
    readonly property string monoFont: "JetBrains Mono"

    readonly property int fontSmall: 13
    readonly property int fontNormal: 16
    readonly property int fontLarge: 20
    readonly property int fontTitle: 28

    readonly property int cut: 12            // default chamfer size
    readonly property real borderWidth: 1.5
    readonly property int panelHeight: 56
}
