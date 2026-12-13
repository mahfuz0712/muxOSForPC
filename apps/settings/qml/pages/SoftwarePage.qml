import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    property var results: []
    property var installed: ({})
    property string term: ""
    signal pickFileRequested(var callback)

    function helper(args, label) {
        if (job.running) return
        log.clear(); log.append(label)
        job.run("pkexec", ["/usr/bin/mux-system-helper"].concat(args))
    }
    function search() {
        const t = field.text.trim()
        if (t.length < 2) return
        term = t; results = []
        find.run("apt-cache", ["search", "--names-only", t])
    }
    Proc { id: find; onFinished: (c, out) => {
        const l = []
        for (const line of out.split("\n")) { const i = line.indexOf(" - "); if (i > 0) l.push({ name: line.slice(0, i), desc: line.slice(i + 3) }) }
        l.sort((a, b) => (a.name === page.term ? -1 : b.name === page.term ? 1 : a.name.length - b.name.length))
        page.results = l.slice(0, 40)
        if (page.results.length > 0) chk.run("dpkg-query", ["-W", "-f=${Package} ${db:Status-Abbrev}\\n"].concat(page.results.map(r => r.name)))
    } }
    Proc { id: chk; onFinished: (c, out) => {
        const s = {}; for (const line of out.split("\n")) { const p = line.split(" "); if (p.length >= 2 && p[1].indexOf("ii") === 0) s[p[0]] = true }
        page.installed = s } }
    Proc {
        id: job
        onLine: (l) => log.append(l)
        onFinished: (code, out, err) => { log.append(code === 0 ? "Done." : (err.trim().split("\n").pop() || "Failed (exit code " + code + ").")); if (page.term !== "") page.search() }
    }

    Text { text: "zApps Store"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "muxOS is Debian: everything in the Debian archive can be installed here. Needs an internet connection."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }
    HudTextField { id: field; Layout.fillWidth: true; placeholderText: "Search packages (e.g. vlc, gimp, build-essential)"; iconName: "search"
        showAction: true; onAccepted: page.search(); onActionTriggered: page.search() }

    Repeater {
        model: page.results
        delegate: Rectangle {
            required property var modelData
            readonly property bool isIn: page.installed[modelData.name] === true
            Layout.fillWidth: true
            implicitHeight: r.implicitHeight + 16
            color: "transparent"; border.color: isIn ? Theme.accent : Theme.accentDim
            RowLayout {
                id: r
                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.margins: 12; spacing: 10
                Column {
                    Layout.fillWidth: true
                    Text { width: parent.width; text: modelData.name + (isIn ? "   (installed)" : ""); color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; elide: Text.ElideRight }
                    Text { width: parent.width; text: modelData.desc; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall; elide: Text.ElideRight }
                }
                HudButton {
                    text: isIn ? "Remove" : "Install"; primary: !isIn; danger: isIn; enabled: !job.running
                    onClicked: page.helper([isIn ? "apt-remove" : "apt-install", modelData.name], (isIn ? "Removing " : "Installing ") + modelData.name + "…")
                }
            }
        }
    }
    Text { visible: page.term !== "" && page.results.length === 0 && !find.running; text: "No packages found for “" + page.term + "”."; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }

    Flow {
        Layout.fillWidth: true; Layout.topMargin: 8; spacing: 8
        HudButton { text: "Install a .deb file…"; iconName: "file"; enabled: !job.running
            onClicked: page.pickFileRequested(function (path) { page.helper(["deb-install", path], "Installing " + path + "…") }) }
        HudButton { text: "Refresh package lists"; iconName: "refresh"; enabled: !job.running; onClicked: page.helper(["apt-update"], "Updating package lists…") }
        HudButton { text: "Upgrade all software"; iconName: "arrow-up"; enabled: !job.running; onClicked: page.helper(["apt-upgrade"], "Upgrading installed software…") }
    }
    LogBox { id: log; Layout.fillWidth: true; visible: text !== "" }
}
