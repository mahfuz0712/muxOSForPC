import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8

    // Wallpapers are discovered in <datadir>/wallpapers for every Mux data dir (user dir first).
    readonly property var wallpapers: {
        const seen = {}
        const out = []
        const dirs = Config.dataDirs
        for (let d = 0; d < dirs.length; ++d) {
            const files = FileOps.listFiles(dirs[d] + "/wallpapers", ["*.png", "*.jpg", "*.jpeg", "*.webp"])
            for (let i = 0; i < files.length; ++i) {
                const base = FileOps.baseName(files[i])
                if (seen[base]) continue
                seen[base] = true
                out.push({ path: files[i], name: base.replace(/\.[^.]+$/, "").replace(/^muxos-/, "").replace(/[-_]/g, " ") })
            }
        }
        return out
    }

    // ---- theme: accent colour, glow, transparency (all live, no restart) -------------------------
    Text {
        text: "Theme"
        color: Theme.accent
        font.family: Theme.displayFont
        font.pixelSize: Theme.fontLarge
    }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "muxOS is always dark; there is no light mode. You can change the accent colour, glow and transparency."
        color: Theme.textDim
        font.family: Theme.uiFont
        font.pixelSize: Theme.fontSmall
    }
    SettingRow {
        title: "Accent colour"
        Flow {
            width: 300
            spacing: 8
            Repeater {
                model: ["#00D9F5", "#00E676", "#FF5370", "#FFB300", "#B388FF", "#FF4081", "#40C4FF", "#FFFFFF"]
                delegate: Rectangle {
                    required property string modelData
                    width: 30; height: 30
                    color: modelData
                    border.width: Config.accentColor.toLowerCase() === modelData.toLowerCase() ? 3 : 1
                    border.color: Config.accentColor.toLowerCase() === modelData.toLowerCase() ? "white" : "#555555"
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.accentColor = modelData }
                }
            }
        }
    }
    SettingRow {
        title: "Custom accent"
        description: "Hex colour, for example #7CFC00."
        HudTextField {
            width: 140
            placeholderText: "#00D9F5"
            text: Config.accentColor
            onAccepted: Config.accentColor = text
        }
    }
    SettingRow {
        title: "Glow"
        description: "0 turns the glow off, which also makes the desktop lighter on slow graphics."
        RowLayout {
            width: 260
            HudSlider {
                Layout.fillWidth: true
                from: 0; to: 100; stepSize: 5
                value: Config.glowLevel
                onMoved: Config.glowLevel = value
            }
            Text { text: Config.glowLevel + "%"; color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
        }
    }
    SettingRow {
        title: "Transparency"
        description: "How see-through panels, the dock and windows are. 100% is solid. Applies to apps when they are opened."
        RowLayout {
            width: 260
            HudSlider {
                Layout.fillWidth: true
                from: 40; to: 100; stepSize: 2
                value: Config.uiOpacity
                onMoved: Config.uiOpacity = value
            }
            Text { text: Config.uiOpacity + "%"; color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
        }
    }
    HudButton { text: "Reset theme"; iconName: "refresh"; onClicked: { Config.accentColor = "#00D9F5"; Config.glowLevel = 35; Config.uiOpacity = 92 } }

    Item { Layout.preferredHeight: 12 }
    // The wallpaper being previewed (not applied until "Apply" is pressed).
    property string selected: Config.wallpaper

    Text {
        text: "Wallpaper"
        color: Theme.accent
        font.family: Theme.displayFont
        font.pixelSize: Theme.fontLarge
    }
    Rectangle {
        Layout.alignment: Qt.AlignLeft
        Layout.preferredWidth: Math.min(480, page.width)
        Layout.preferredHeight: Layout.preferredWidth * 9 / 16
        color: "black"
        border.color: Theme.accent
        border.width: 1
        Image {
            anchors.fill: parent
            anchors.margins: 1
            source: page.selected !== "" ? "file://" + page.selected : ""
            sourceSize.width: 960          // preview decode only
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    HudButton {
        text: page.selected === Config.wallpaper ? "Current wallpaper" : "Apply"
        primary: true
        iconName: "check"
        enabled: page.selected !== Config.wallpaper
        onClicked: Config.wallpaper = page.selected
    }
    Text {
        visible: page.wallpapers.length === 0
        text: "No wallpapers found."
        color: Theme.textDim
        font.family: Theme.uiFont
        font.pixelSize: Theme.fontNormal
    }
    Flow {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: page.wallpapers
            delegate: Item {
                required property var modelData
                width: 192
                height: 140
                readonly property bool active: page.selected === modelData.path
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: parent.active ? Theme.accent : Theme.accentDim
                    border.width: parent.active ? 3 : 1
                }
                Image {
                    anchors.fill: parent
                    anchors.margins: 4
                    anchors.bottomMargin: 28
                    source: "file://" + modelData.path
                    sourceSize.width: 384   // thumbnail decode only
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.name
                    color: Theme.accent
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.fontSmall
                    font.capitalization: Font.Capitalize
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.selected = modelData.path }
            }
        }
    }

    SettingRow {
        title: "Wallpaper style"
        HudComboBox {
            width: 180
            model: [
                { text: "Fill", value: "fill" }, { text: "Fit", value: "fit" },
                { text: "Stretch", value: "stretch" }, { text: "Center", value: "center" },
                { text: "Tile", value: "tile" }
            ]
            currentIndex: Math.max(0, ["fill", "fit", "stretch", "center", "tile"].indexOf(Config.wallpaperStyle))
            onActivated: (i) => Config.wallpaperStyle = model[i].value
        }
    }

    Text {
        Layout.topMargin: 16
        text: "Lock screen"
        color: Theme.accent
        font.family: Theme.displayFont
        font.pixelSize: Theme.fontLarge
    }
    SettingRow {
        title: "Lock screen theme"
        description: "Drop your own theme into ~/.local/share/mux/lockscreens/<name>/Main.qml. A broken theme falls back to the default."
        HudComboBox {
            width: 220
            model: LockThemes.themes.map(n => ({ text: n, value: n }))
            currentIndex: Math.max(0, LockThemes.themes.indexOf(Config.lockscreenTheme))
            onActivated: (i) => Config.lockscreenTheme = model[i].value
        }
    }
    HudButton {
        text: "Rescan themes"
        iconName: "refresh"
        onClicked: LockThemes.refresh()
    }
}
