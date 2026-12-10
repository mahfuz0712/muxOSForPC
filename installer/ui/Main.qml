import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Mux
import MuxInstaller

Window {
    id: win
    width: 900
    height: 620
    minimumWidth: 480
    minimumHeight: 460
    visible: true
    color: Theme.bg
    title: "Install muxOS"

    // 0 Welcome · 1 Disk · 2 Account · 3 Summary · 4 Installing · 5 Complete
    property int step: 0
    property int diskIndex: -1
    property string errorText: ""
    property bool confirmed: false
    readonly property var disk: diskIndex >= 0 ? backend.disks[diskIndex] : null
    readonly property var stepNames: ["Welcome", "Disk", "Account", "Summary", "Install", "Done"]

    InstallerBackend {
        id: backend
        dryRun: Qt.application.arguments.indexOf("--dry-run") >= 0
        onFinished: (ok, message) => {
            win.errorText = ok ? "" : message
            win.step = 5
            win.ok = ok
        }
    }
    property bool ok: false


    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // step indicator
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8
            Repeater {
                model: win.stepNames
                delegate: Text {
                    required property string modelData
                    required property int index
                    text: (index + 1) + " " + modelData
                    visible: win.width > 640 || index === win.step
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

            StackLayout {
                anchors.fill: parent
                anchors.margins: 24
                currentIndex: win.step

                // 0 — Welcome
                ColumnLayout {
                    spacing: 14
                    MuxLogo { size: 96 }
                    Text { text: "Welcome to muxOS"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontTitle }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: "muxOS is a Debian-based operating system with its own desktop environment. This installer will put it on a disk of your choice."
                        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: "Version 0.1 can only erase an entire disk. Installing next to Windows or another system is not supported yet."
                        color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
                    }
                    Text {
                        visible: !backend.uefi && !backend.dryRun
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: "This computer did not boot in UEFI mode. Legacy BIOS is not supported by this installer yet."
                        color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
                    }
                    Text {
                        visible: backend.dryRun
                        text: "DRY-RUN MODE: nothing will be written to disk."
                        color: Theme.success; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
                    }
                    Item { Layout.fillHeight: true }
                }

                // 1 — Disk
                ColumnLayout {
                    spacing: 10
                    Text { text: "Choose the disk to erase"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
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
                            MouseArea { anchors.fill: parent; onClicked: win.diskIndex = index }
                        }
                    }
                    Text {
                        visible: backend.disks.length === 0
                        text: "No disks found."
                        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
                    }
                    HudButton { text: "Rescan"; iconName: "refresh"; onClicked: backend.refreshDisks() }
                }

                // 2 — Account
                ColumnLayout {
                    id: acct
                    spacing: 8
                    property alias fullname: fFull.text
                    property alias username: fUser.text
                    property alias hostname: fHost.text
                    property alias password: fPw.text
                    property alias password2: fPw2.text
                    Text { text: "Your account"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
                    HudTextField { id: fFull; Layout.fillWidth: true; placeholderText: "Full name"; iconName: "user" }
                    HudTextField { id: fUser; Layout.fillWidth: true; placeholderText: "User name (lowercase)"; iconName: "accounts" }
                    HudTextField { id: fHost; Layout.fillWidth: true; placeholderText: "Computer name"; text: "muxos"; iconName: "computer" }
                    HudTextField { id: fPw; Layout.fillWidth: true; placeholderText: "Password"; echoMode: TextInput.Password; iconName: "lock" }
                    HudTextField { id: fPw2; Layout.fillWidth: true; placeholderText: "Repeat password"; echoMode: TextInput.Password; iconName: "lock" }
                    Item { Layout.fillHeight: true }
                }

                // 3 — Summary
                ColumnLayout {
                    spacing: 10
                    Text { text: "Ready to install"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: Theme.textDim; font.family: Theme.monoFont; font.pixelSize: Theme.fontNormal
                        text: win.disk
                              ? "Disk:      " + win.disk.path + " (" + win.disk.sizeText + ")\n"
                                + "User:      " + acct.username + "\n"
                                + "Computer:  " + acct.hostname + "\n"
                                + "Layout:    GPT, 512 MiB EFI system partition + ext4 root"
                              : ""
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: win.disk ? "Everything on " + win.disk.path + " will be permanently erased." : ""
                        color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; font.bold: true
                    }
                    Row {
                        spacing: 12
                        HudSwitch { checked: win.confirmed; onToggled: win.confirmed = !win.confirmed }
                        Text { text: "I understand, erase this disk"; color: Theme.accent; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal; anchors.verticalCenter: parent.verticalCenter }
                    }
                    Item { Layout.fillHeight: true }
                }

                // 4 — Installing
                ColumnLayout {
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
                    Item { Layout.fillHeight: true }
                }

                // 5 — Done
                ColumnLayout {
                    spacing: 14
                    Item { Layout.fillHeight: true }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: win.ok ? "muxOS is installed" : "Installation failed"
                        color: win.ok ? Theme.success : Theme.danger
                        font.family: Theme.displayFont; font.pixelSize: Theme.fontTitle
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: win.ok ? "Remove the installation medium and restart." : win.errorText
                        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: win.errorText !== "" && win.step < 4
            text: win.errorText
            color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            HudButton {
                text: "Back"
                visible: win.step > 0 && win.step < 4
                onClicked: { win.errorText = ""; win.step-- }
            }
            Item { Layout.fillWidth: true }
            HudButton {
                text: "Quit"
                visible: win.step === 0 || win.step === 5 && !win.ok
                onClicked: Qt.quit()
            }
            HudButton {
                primary: true
                visible: win.step < 4 || (win.step === 5 && win.ok)
                text: win.step === 3 ? "Install" : (win.step === 5 ? "Restart" : "Next")
                onClicked: {
                    win.errorText = ""
                    if (win.step === 0) {
                        if (!backend.uefi && !backend.dryRun) { win.errorText = "UEFI boot is required."; return }
                        win.step = 1
                    } else if (win.step === 1) {
                        if (win.diskIndex < 0) { win.errorText = "Select a disk first."; return }
                        win.step = 2
                    } else if (win.step === 2) {
                        const e = backend.validateAccount(acct.username, acct.hostname, acct.password, acct.password2)
                        if (e !== "") { win.errorText = e; return }
                        win.step = 3
                    } else if (win.step === 3) {
                        if (!win.confirmed) { win.errorText = "Confirm that the disk may be erased."; return }
                        win.step = 4
                        backend.install({
                            disk: win.disk.path,
                            hostname: acct.hostname,
                            username: acct.username,
                            fullname: acct.fullname !== "" ? acct.fullname : acct.username,
                            password: acct.password,
                            timezone: "UTC",
                            locale: "en_US.UTF-8",
                            keyboard: "us"
                        })
                    } else if (win.step === 5) {
                        backend.reboot()
                    }
                }
            }
        }
    }
}
