pragma Singleton
import QtQuick
import Mux

// MUX design language tokens. Everything visual in muxOS reads from here.
QtObject {
    // Accent colour, glow strength and panel opacity come from Settings > Appearance (mux.conf, live).
    readonly property color accent: Config.accentColor
    readonly property color accentDim: Qt.darker(accent, 1.7)
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.16)
    readonly property color hoverFill: Qt.rgba(accent.r, accent.g, accent.b, 0.10)
    readonly property color pressFill: Qt.rgba(accent.r, accent.g, accent.b, 0.26)
    readonly property color textDim: Qt.tint(Qt.rgba(0.62, 0.62, 0.62, 1), Qt.rgba(accent.r, accent.g, accent.b, 0.45))
    readonly property real glowStrength: Config.glowLevel / 100       // 0..1
    readonly property real glowAlpha: 0.20 * glowStrength              // alpha of the halo stroke
    readonly property real opacityLevel: Config.uiOpacity / 100        // 0.4..1
    readonly property color bg: "#000000"
    readonly property color panelFill: Qt.rgba(0.01, 0.03, 0.04, opacityLevel)
    readonly property color windowFill: Qt.rgba(0, 0, 0, opacityLevel)
    readonly property color fieldFill: Qt.rgba(0.01, 0.035, 0.045, Math.min(1, opacityLevel + 0.1))
    readonly property color menuFill: Qt.rgba(0.01, 0.03, 0.04, Math.min(1, opacityLevel + 0.05))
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
