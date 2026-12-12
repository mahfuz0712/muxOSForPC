import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    id: page
    spacing: 8
    Component.onCompleted: SystemStatus.refresh()

    Text { text: "Account"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    SettingRow { title: "This computer's user"; description: SystemInfo.userName + " @ " + SystemInfo.hostname }

    Text { text: "XMR ID"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontNormal + 2; Layout.topMargin: 10 }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Your XMR account (the same one used on the XMR Lab website and app)."
        color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontNormal
    }

    // signed in
    ColumnLayout {
        visible: XmrId.signedIn
        Layout.fillWidth: true
        SettingRow { title: XmrId.name !== "" ? XmrId.name : "Signed in"; description: XmrId.email
            HudButton { text: "Sign out"; danger: true; onClicked: XmrId.signOut() } }
    }

    // signed out
    ColumnLayout {
        visible: !XmrId.signedIn
        Layout.fillWidth: true
        spacing: 8
        HudTextField { id: server; Layout.fillWidth: true; placeholderText: "XMR ID server address, e.g. https://api.example.com"; iconName: "globe"; text: XmrId.server
            onEditingFinished: XmrId.server = text }
        HudTextField { id: portal; Layout.fillWidth: true; placeholderText: "XMR website address (for sign-up and sign-in)"; iconName: "globe"; text: XmrId.portal
            onEditingFinished: XmrId.portal = text }
        RowLayout {
            HudButton { text: "Open the XMR website to sign up / sign in"; iconName: "user"; onClicked: { XmrId.server = server.text; XmrId.portal = portal.text; XmrId.openPortal() } }
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: "Sign in with Google on the website, then paste your session token here. (Signing in directly from this computer needs support on the XMR server that is not there yet.)"
            color: Theme.textDim; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall
        }
        HudTextField { id: token; Layout.fillWidth: true; placeholderText: "Session token"; echoMode: TextInput.Password; iconName: "lock"
            onAccepted: signBtn.clicked() }
        HudButton { id: signBtn; text: XmrId.busy ? "Checking…" : "Sign in"; primary: true; enabled: !XmrId.busy
            onClicked: { XmrId.server = server.text; XmrId.signInWithToken(token.text); token.text = "" } }
    }
    Text { visible: XmrId.error !== ""; Layout.fillWidth: true; text: XmrId.error; wrapMode: Text.WordWrap; color: Theme.danger; font.family: Theme.uiFont; font.pixelSize: Theme.fontSmall }
}
