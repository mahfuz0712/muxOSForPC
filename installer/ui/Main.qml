import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Mux
import MuxInstaller

Window {
    id: win
    width: 900
    height: 640
    minimumWidth: 480
    minimumHeight: 480
    visible: true
    color: Theme.bg
    title: "Install muxOS"

    // ---- wizard state -------------------------------------------------------------------------
    property string mode: "erase"            // "erase" | "alongside"
    property int step: 0
    property int diskIndex: -1
    property int winIndex: -1                // index into disk.partitions (alongside)
    property real minWinBytes: 0
    property int shrinkMiB: 61440
    property string errorText: ""
    property bool confirmed: false
    property bool ok: false
    readonly property var disk: diskIndex >= 0 && diskIndex < backend.disks.length ? backend.disks[diskIndex] : null
    readonly property var winPart: disk && winIndex >= 0 ? disk.partitions[winIndex] : null
    readonly property var espPart: {
        if (!disk) return null
        for (const p of disk.partitions) if (p.isEsp) return p
        return null
    }
    readonly property var steps: mode === "erase"
        ? ["welcome", "type", "disk", "location", "account", "summary", "install", "done"]
        : ["welcome", "type", "disk", "size", "location", "account", "summary", "install", "done"]
    readonly property string stepId: steps[step]
    // A Windows install is only offered when the disk looks like one: a big NTFS partition next to an EFI system partition.
    readonly property bool windowsFound: {
        for (const d of backend.disks) {
            let esp = false, ntfs = false
            for (const p of d.partitions) {
                if (p.isEsp) esp = true
                if (p.isNtfs && p.size > 20e9) ntfs = true
            }
            if (esp && ntfs) return true
        }
        return false
    }
    onWindowsFoundChanged: if (!windowsFound && mode === "alongside") mode = "erase"
    readonly property var stepNames: ({ welcome: "Welcome", type: "Type", disk: "Disk", size: "Size", location: "Location",
                                        account: "Account", summary: "Summary", install: "Install", done: "Done" })
    readonly property int maxShrinkMiB: winPart ? Math.floor((winPart.size - minWinBytes) / 1048576) - 1024 : 0

    InstallerBackend {
        id: backend
        dryRun: Qt.application.arguments.indexOf("--dry-run") >= 0
        onFinished: (success, message) => {
            win.errorText = success ? "" : message
            win.ok = success
            win.step = win.steps.indexOf("done")
        }
    }

    readonly property var tzList: backend.timezones()
    readonly property var languages: [
        { text: "English (United States)", value: "en_US.UTF-8" }, { text: "English (United Kingdom)", value: "en_GB.UTF-8" },
        { text: "বাংলা (Bangladesh)", value: "bn_BD.UTF-8" }, { text: "हिन्दी (India)", value: "hi_IN.UTF-8" },
        { text: "Deutsch", value: "de_DE.UTF-8" }, { text: "Français", value: "fr_FR.UTF-8" },
        { text: "Español", value: "es_ES.UTF-8" }, { text: "Português (Brasil)", value: "pt_BR.UTF-8" },
        { text: "Русский", value: "ru_RU.UTF-8" }, { text: "Türkçe", value: "tr_TR.UTF-8" },
        { text: "Bahasa Indonesia", value: "id_ID.UTF-8" }, { text: "日本語", value: "ja_JP.UTF-8" },
        { text: "中文 (简体)", value: "zh_CN.UTF-8" }, { text: "العربية", value: "ar_SA.UTF-8" } ]
    readonly property var layouts: [
        { text: "English (US)", value: "us" }, { text: "English (UK)", value: "gb" }, { text: "Bangla (Bangladesh)", value: "bd" },
        { text: "Hindi (India)", value: "in" }, { text: "German", value: "de" }, { text: "French", value: "fr" },
        { text: "Spanish", value: "es" }, { text: "Portuguese (Brazil)", value: "br" }, { text: "Russian", value: "ru" },
        { text: "Turkish", value: "tr" }, { text: "Japanese", value: "jp" }, { text: "Arabic", value: "ara" } ]

    component Heading: Text {
        color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge
    }
    component Body: Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }
    component Choice: Rectangle {
        id: ch
        property bool selected: false
        property string title: ""
        property string subtitle: ""
        property bool enabledChoice: true
        signal picked()
        Layout.fillWidth: true
        implicitHeight: 74
        color: selected ? Theme.accentSoft : "transparent"
        border.color: selected ? Theme.accent : Theme.accentDim
        opacity: enabledChoice ? 1 : 0.45
        Column {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 16
            spacing: 4
            Text { text: ch.title; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal + 1; font.bold: true }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: ch.subtitle; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
        }
        MouseArea { anchors.fill: parent; enabled: ch.enabledChoice; onClicked: ch.picked() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8
            Repeater {
                model: win.steps
                delegate: Text {
                    required property string modelData
                    required property int index
                    text: (index + 1) + " " + win.stepNames[modelData]
                    visible: win.width > 760 || index === win.step
                    color: index === win.step ? Theme.accent : Theme.accentDim
                    font.family: Theme.displayFont
                    font.pixelSize: Theme.fontSmall
                    font.bold: index === win.step
                }
            }
        }

        HudFrame {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Item {
                id: pages
                anchors.fill: parent
                anchors.margins: 24

                // ---- welcome ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "welcome"
                    spacing: 14
                    MuxLogo { size: 96 }
                    Text { text: "Welcome to muxOS"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontTitle }
                    Body { text: "muxOS is a Debian-based operating system with its own desktop environment. This installer sets it up on this computer: on the whole disk, or next to Windows." }
                    Body {
                        visible: !backend.uefi && !backend.dryRun
                        text: "This computer did not boot in UEFI mode. Legacy BIOS is not supported by this installer yet."
                        color: Theme.danger
                    }
                    Text {
                        visible: backend.dryRun
                        text: "DRY-RUN MODE: nothing will be written to disk."
                        color: Theme.success; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
                    }
                    Item { Layout.fillHeight: true }
                }

                // ---- install type ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "type"
                    spacing: 12
                    Heading { text: "How do you want to install muxOS?" }
                    Choice {
                        selected: win.mode === "alongside"
                        enabledChoice: win.windowsFound
                        title: "Install alongside Windows"
                        subtitle: win.windowsFound
                            ? "Makes room by shrinking your Windows partition. Windows and your files stay; you choose which system to start when the computer boots."
                            : "Not available: no Windows installation was found on this computer."
                        onPicked: win.mode = "alongside"
                    }
                    Choice {
                        selected: win.mode === "erase"
                        title: "Erase a disk and install muxOS"
                        subtitle: "Removes everything on the disk you choose and uses all of it for muxOS."
                        onPicked: win.mode = "erase"
                    }
                    Item { Layout.fillHeight: true }
                }

                // ---- disk ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "disk"
                    spacing: 10
                    Heading { text: win.mode === "erase" ? "Choose the disk to erase" : "Choose the disk that has Windows" }
                    ListView {
                        id: diskList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: backend.disks
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: diskList.width
                            height: 56
                            color: index === win.diskIndex ? Theme.accentSoft : "transparent"
                            border.color: index === win.diskIndex ? Theme.accent : Theme.accentDim
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 14
                                spacing: 14
                                HudIcon { name: "computer"; size: 26; anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { text: modelData.model !== "" ? modelData.model : "Disk"; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal }
                                    Text {
                                        text: modelData.path + "  ·  " + modelData.sizeText + (modelData.removable ? "  ·  removable" : "")
                                        color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall
                                    }
                                }
                            }
                            MouseArea { anchors.fill: parent; onClicked: { win.diskIndex = index; win.winIndex = -1 } }
                        }
                    }
                    Body { visible: backend.disks.length === 0; text: "No disks found." }
                    Body {
                        visible: win.mode === "alongside" && win.disk !== null
                        text: "Windows partition (NTFS):"
                    }
                    Flow {
                        visible: win.mode === "alongside" && win.disk !== null
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: win.disk ? win.disk.partitions : []
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                visible: modelData.isNtfs || modelData.bitlocker
                                width: visible ? 260 : 0; height: visible ? 48 : 0
                                color: index === win.winIndex ? Theme.accentSoft : "transparent"
                                border.color: index === win.winIndex ? Theme.accent : Theme.accentDim
                                opacity: modelData.bitlocker ? 0.5 : 1
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left; anchors.leftMargin: 10
                                    Text { text: modelData.path + (modelData.label !== "" ? "  " + modelData.label : ""); color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontSmall }
                                    Text { text: modelData.bitlocker ? "BitLocker: not supported" : modelData.sizeText + " NTFS"; color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
                                }
                                MouseArea { anchors.fill: parent; enabled: !modelData.bitlocker; onClicked: win.winIndex = index }
                            }
                        }
                    }
                    HudButton { text: "Rescan"; iconName: "refresh"; onClicked: backend.refreshDisks() }
                }

                // ---- size (alongside) ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "size"
                    spacing: 12
                    Heading { text: "How much space for muxOS?" }
                    Body { text: "Windows keeps the rest. Pick at least 20 GB; 60 GB or more is comfortable." }
                    Text {
                        text: (win.shrinkMiB / 1024).toFixed(0) + " GB for muxOS   ·   " + (((win.winPart ? win.winPart.size : 0) / 1073741824) - win.shrinkMiB / 1024).toFixed(0) + " GB stays with Windows"
                        color: Theme.accent; font.family: Theme.monoFont; font.pixelSize: Theme.fontLarge
                    }
                    HudSlider {
                        Layout.fillWidth: true
                        from: 20480; to: Math.max(20480 + 1024, win.maxShrinkMiB); stepSize: 1024
                        value: win.shrinkMiB
                        onMoved: win.shrinkMiB = Math.round(value / 1024) * 1024
                    }
                    Body {
                        text: "Before you continue: back up important files. In Windows, turn off Fast Startup and BitLocker, and shut Windows down completely. Resizing a partition is safe when it finishes, but a power cut in the middle can damage Windows."
                        color: Theme.danger
                    }
                    Item { Layout.fillHeight: true }
                }

                // ---- location / language / keyboard ----
                ColumnLayout {
                    id: loc
                    anchors.fill: parent
                    visible: win.stepId === "location"
                    spacing: 10
                    property string timezone: tzCombo.currentText === "" ? "UTC" : tzCombo.currentText
                    property string locale: langCombo.currentValue
                    property string keyboard: kbCombo.currentValue
                    Heading { text: "Where are you?" }
                    Body { text: "Time zone (your location sets the clock)" }
                    HudComboBox {
                        id: tzCombo
                        Layout.fillWidth: true
                        model: win.tzList
                        currentIndex: Math.max(0, win.tzList.indexOf("UTC"))
                        onActivated: (i) => currentIndex = i
                    }
                    Body { text: "Language" }
                    HudComboBox { id: langCombo; Layout.fillWidth: true; model: win.languages; currentIndex: 0; onActivated: (i) => currentIndex = i }
                    Body { text: "Keyboard layout" }
                    HudComboBox { id: kbCombo; Layout.fillWidth: true; model: win.layouts; currentIndex: 0; onActivated: (i) => currentIndex = i }
                    Item { Layout.fillHeight: true }
                }

                // ---- account ----
                ColumnLayout {
                    id: acct
                    anchors.fill: parent
                    visible: win.stepId === "account"
                    spacing: 8
                    property alias fullname: fFull.text
                    property alias username: fUser.text
                    property alias hostname: fHost.text
                    property alias password: fPw.text
                    property alias password2: fPw2.text
                    Heading { text: "Your account" }
                    HudTextField { id: fFull; Layout.fillWidth: true; placeholderText: "Your name"; iconName: "user" }
                    HudTextField { id: fUser; Layout.fillWidth: true; placeholderText: "User name (lowercase)"; iconName: "accounts" }
                    HudTextField { id: fHost; Layout.fillWidth: true; placeholderText: "Computer name"; text: "muxos"; iconName: "computer" }
                    HudTextField { id: fPw; Layout.fillWidth: true; placeholderText: "Password"; echoMode: TextInput.Password; iconName: "lock" }
                    HudTextField { id: fPw2; Layout.fillWidth: true; placeholderText: "Repeat password"; echoMode: TextInput.Password; iconName: "lock" }
                    Item { Layout.fillHeight: true }
                }

                // ---- summary ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "summary"
                    spacing: 10
                    Heading { text: "Ready to install" }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
                        text: !win.disk ? "" :
                              (win.mode === "erase"
                               ? "Mode:      erase disk\nDisk:      " + win.disk.path + " (" + win.disk.sizeText + ")\nLayout:    GPT, 512 MiB EFI + ext4 root\n"
                               : "Mode:      alongside Windows\nWindows:   " + (win.winPart ? win.winPart.path : "") + " shrinks by " + (win.shrinkMiB / 1024).toFixed(0) + " GB\nEFI:       " + (win.espPart ? win.espPart.path + " (kept, shared with Windows)" : "?") + "\n")
                              + "User:      " + acct.username + "\nComputer:  " + acct.hostname
                              + "\nTime zone: " + loc.timezone + "\nLanguage:  " + langCombo.currentText + "\nKeyboard:  " + kbCombo.currentText
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: !win.disk ? "" : (win.mode === "erase"
                              ? "Everything on " + win.disk.path + " will be permanently erased."
                              : "Windows will be shrunk and muxOS added to the boot menu. Your Windows files are kept.")
                        color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; font.bold: true
                    }
                    Row {
                        spacing: 12
                        HudSwitch { checked: win.confirmed; onToggled: win.confirmed = !win.confirmed }
                        Text {
                            text: win.mode === "erase" ? "I understand, erase this disk" : "I have a backup and want to continue"
                            color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    Item { Layout.fillHeight: true }
                }

                // ---- installing ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "install"
                    spacing: 16
                    Item { Layout.fillHeight: true }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "Installing muxOS…"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 14
                        color: "transparent"
                        border.color: Theme.accent
                        Rectangle {
                            x: 2; y: 2; height: parent.height - 4
                            width: (parent.width - 4) * backend.progress / 100
                            color: Theme.accent
                            Behavior on width { NumberAnimation { duration: 200 } }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: backend.progress + "%  ·  " + backend.status; color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal }
                    Body { horizontalAlignment: Text.AlignHCenter; text: "Do not turn off the computer."; color: Theme.danger }
                    Item { Layout.fillHeight: true }
                }

                // ---- done ----
                ColumnLayout {
                    anchors.fill: parent
                    visible: win.stepId === "done"
                    spacing: 14
                    Item { Layout.fillHeight: true }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: win.ok ? "muxOS is installed" : "Installation failed"
                        color: win.ok ? Theme.success : Theme.danger
                        font.family: Theme.displayFont; font.pixelSize: Theme.fontTitle
                    }
                    Body {
                        horizontalAlignment: Text.AlignHCenter
                        text: win.ok ? "Remove the installation medium and restart." : win.errorText
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: win.errorText !== "" && win.stepId !== "install" && win.stepId !== "done"
            text: win.errorText
            color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            HudButton {
                text: "Back"
                visible: win.step > 0 && win.stepId !== "install" && win.stepId !== "done"
                onClicked: { win.errorText = ""; win.step-- }
            }
            Item { Layout.fillWidth: true }
            HudButton {
                text: "Quit"
                visible: win.stepId === "welcome" || (win.stepId === "done" && !win.ok)
                onClicked: Qt.quit()
            }
            HudButton {
                primary: true
                visible: win.stepId !== "install" && (win.stepId !== "done" || win.ok)
                text: win.stepId === "summary" ? "Install" : (win.stepId === "done" ? "Restart" : "Next")
                onClicked: win.next()
            }
        }
    }

    function next() {
        errorText = ""
        switch (stepId) {
        case "welcome":
            if (!backend.uefi && !backend.dryRun) { errorText = "UEFI boot is required."; return }
            break
        case "disk":
            if (diskIndex < 0) { errorText = "Select a disk first."; return }
            if (mode === "alongside") {
                if (!winPart) { errorText = "Select the Windows (NTFS) partition."; return }
                if (!espPart) { errorText = "This disk has no EFI system partition, so Windows here is not a UEFI install. Alongside installation needs one."; return }
                const r = backend.probeWindows(winPart.path)
                if (!r.ok) { errorText = r.error; return }
                minWinBytes = r.minBytes
                if (maxShrinkMiB < 20480) { errorText = "There is not enough free space inside Windows. Free up space in Windows (or choose 'Erase a disk')."; return }
                shrinkMiB = Math.min(Math.max(20480, Math.min(61440, maxShrinkMiB)), maxShrinkMiB)
            }
            break
        case "account": {
            const e = backend.validateAccount(acct.username, acct.hostname, acct.password, acct.password2)
            if (e !== "") { errorText = e; return }
            break
        }
        case "summary": {
            if (!confirmed) { errorText = "Please confirm to continue."; return }
            const cfg = {
                mode: mode,
                disk: disk.path,
                hostname: acct.hostname,
                username: acct.username,
                fullname: acct.fullname !== "" ? acct.fullname : acct.username,
                password: acct.password,
                timezone: loc.timezone,
                locale: loc.locale,
                keyboard: loc.keyboard
            }
            if (mode === "alongside") {
                cfg.windowsPartition = winPart.path
                cfg.espPartition = espPart.path
                cfg.shrinkMiB = shrinkMiB
            }
            step++
            backend.install(cfg)
            return
        }
        case "done":
            backend.reboot()
            return
        }
        step++
    }
}
