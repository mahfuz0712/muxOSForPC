import QtQuick
import Mux

// Bottom dock: launcher button, pinned apps, running windows that are not pinned (minimized ones
// stay here so they can be restored), show-desktop. Left click launches / restores / minimizes,
// right click pins / unpins. The pinned list lives in mux.conf: [dock] pinned=files,terminal,...
HudFrame {
    id: dock

    property var shell: null          // object with .surfaces (ListModel: appId, minimized, zOrder) and raiseWindow(i)
    signal launcherToggled()
    signal showDesktopRequested()

    cutTL: 16
    cutTR: 16
    cutBL: 0
    cutBR: 0
    fillColor: Theme.panelFill
    width: row.width + 40
    height: 76

    readonly property string defaultPinned: "files,terminal,browser,store,settings"
    readonly property var builtins: ({
        files:    { icon: "folder",   tip: "Files",        tokens: ["mux-files", "files"] },
        terminal: { icon: "terminal", tip: "Terminal",     tokens: ["mux-terminal", "terminal"] },
        browser:  { icon: "globe",    tip: "Web Browser",  tokens: ["nexus", "browser", "chromium"] },
        store:    { icon: "store",    tip: "zApps Store",  tokens: ["zapps", "store"] },
        settings: { icon: "settings", tip: "Settings",     tokens: ["mux-settings", "settings"] },
        camera:    { icon: "camera",   tip: "Camera",       tokens: ["mux-camera", "camera"] }
    })
    property var entries: []

    DesktopEntryModel { id: apps }

    function pinnedList() {
        const v = String(Config.value("dock", "pinned", defaultPinned))
        return v.split(",").map(x => x.trim()).filter(x => x !== "")
    }
    function setPinned(list) { Config.setValue("dock", "pinned", list.join(",")) }

    function stemOf(id) { return String(id).toLowerCase().replace(/\.desktop$/, "") }
    function winMatches(appId, tokens) {
        const a = stemOf(appId)
        if (a === "") return false
        for (const t of tokens) if (t !== "" && (a === t || a.indexOf(t) >= 0)) return true
        return false
    }

    function rebuild() {
        const wins = []
        if (shell && shell.surfaces)
            for (let i = 0; i < shell.surfaces.count; ++i) {
                const w = shell.surfaces.get(i)
                wins.push({ idx: i, appId: w.appId, minimized: w.minimized, active: !w.minimized && w.zOrder > 0 })
            }
        const used = {}
        const out = []
        for (const key of pinnedList()) {
            let e
            if (builtins[key]) e = { key: key, pinned: true, icon: builtins[key].icon, tip: builtins[key].tip, tokens: builtins[key].tokens }
            else {
                const info = apps.entryFor(key)
                if (!info.desktopId) continue
                const exe = String(info.exec).split(" ")[0].split("/").pop().toLowerCase()
                e = { key: key, pinned: true, iconSrc: "image://icon/" + info.icon, tip: info.name,
                      tokens: [stemOf(info.desktopId), exe] }
            }
            e.wins = wins.filter(w => !used[w.idx] && winMatches(w.appId, e.tokens))
            e.wins.forEach(w => used[w.idx] = true)
            out.push(e)
        }
        const groups = {}
        for (const w of wins) {
            if (used[w.idx]) continue
            const k = stemOf(w.appId) || ("win" + w.idx)
            if (!groups[k]) {
                const info = apps.entryFor(w.appId)
                groups[k] = { key: info.desktopId || "", pinned: false, iconSrc: "image://icon/" + (info.icon || w.appId || "application-x-executable"),
                              tip: info.name || w.appId || "Window", tokens: [k], wins: [] }
                out.push(groups[k])
            }
            groups[k].wins.push(w)
        }
        for (const e of out) {
            e.running = e.wins.length > 0
            e.active = e.wins.some(w => w.active)
            e.allMin = e.running && e.wins.every(w => w.minimized)
        }
        entries = out
    }

    Component.onCompleted: rebuild()
    Connections { target: Config; function onChanged() { dock.rebuild() } }
    Connections {
        target: dock.shell ? dock.shell.surfaces : null
        function onModelReset() { dock.rebuild() }
        function onRowsInserted() { dock.rebuild() }
        function onRowsRemoved() { dock.rebuild() }
        function onDataChanged() { dock.rebuild() }
    }

    function launchEntry(e) {
        if (e.key === "") return
        switch (e.key) {
        case "files": ProcessLauncher.openFolder(FileOps.homePath()); break
        case "terminal": ProcessLauncher.openTerminal(); break
        case "browser": ProcessLauncher.openBrowser(); break
        case "store": ProcessLauncher.openSoftwareStore(); break
        case "settings": ProcessLauncher.openSettings(); break
        default: apps.launchById(e.key)
        }
    }
    function clicked(e) {
        if (!e.running) { launchEntry(e); return }
        if (e.active) { for (const w of e.wins) shell.surfaces.setProperty(w.idx, "minimized", true); return }
        const target = e.wins.find(w => w.minimized) || e.wins[0]
        shell.raiseWindow(target.idx)
    }
    function togglePin(e) {
        const list = pinnedList()
        if (e.pinned) setPinned(list.filter(x => x !== e.key))
        else if (e.key !== "" && list.indexOf(e.key) < 0) setPinned(list.concat([e.key]))
    }

    Row {
        id: row
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 4
        spacing: 10

        // launcher button
        Item {
            width: 52; height: 52
            Rectangle { anchors.fill: parent; color: lma.pressed ? Theme.accentSoft : (lma.containsMouse ? Theme.hoverFill : "transparent") }
            HudIcon { name: "apps"; size: 34; anchors.centerIn: parent }
            MouseArea { id: lma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dock.launcherToggled() }
            Accessible.role: Accessible.Button
            Accessible.name: "Applications"
        }
        HudSeparator { vertical: true; height: 44; anchors.verticalCenter: undefined; y: 4 }

        Repeater {
            model: dock.entries
            delegate: Item {
                id: cell
                required property var modelData
                width: 52; height: 52
                Rectangle { anchors.fill: parent; color: ma.pressed ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent") }
                HudIcon {
                    visible: !!cell.modelData.icon
                    name: cell.modelData.icon || ""
                    size: 34
                    anchors.centerIn: parent
                    opacity: cell.modelData.allMin ? 0.55 : 1
                }
                Image {
                    visible: !cell.modelData.icon
                    anchors.centerIn: parent
                    width: 36; height: 36
                    sourceSize: Qt.size(72, 72)
                    source: cell.modelData.iconSrc || ""
                    opacity: cell.modelData.allMin ? 0.55 : 1
                }
                Rectangle {   // running indicator
                    visible: cell.modelData.running
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: cell.modelData.active ? 26 : 8
                    height: 3
                    color: Theme.accent
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => m.button === Qt.RightButton ? dock.togglePin(cell.modelData) : dock.clicked(cell.modelData)
                }
                Accessible.role: Accessible.Button
                Accessible.name: cell.modelData.tip + (cell.modelData.running ? ", running" : "")
            }
        }

        HudSeparator { vertical: true; height: 44; y: 4 }
        Item {
            width: 52; height: 52
            Rectangle { anchors.fill: parent; color: dma.pressed ? Theme.accentSoft : (dma.containsMouse ? Theme.hoverFill : "transparent") }
            HudIcon { name: "display"; size: 34; anchors.centerIn: parent }
            MouseArea { id: dma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dock.showDesktopRequested() }
            Accessible.role: Accessible.Button
            Accessible.name: "Show Desktop"
        }
    }
}
