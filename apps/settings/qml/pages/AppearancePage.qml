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
