import QtQuick
import QtQuick.Layouts
import Mux
import ".."

ColumnLayout {
    spacing: 8
    Text { text: "About"; color: Theme.accent; font.family: Theme.displayFont; font.pixelSize: Theme.fontLarge }
    MuxLogo { size: 96; Layout.alignment: Qt.AlignHCenter }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: SystemInfo.osName + " is based on " + SystemInfo.baseDistro + ". "
              + "It adds its own desktop environment and apps on top of Debian; apt and Debian packages work as usual."
        color: Theme.textDim
        font.family: Theme.uiFont
        font.pixelSize: Theme.fontNormal
    }

    Repeater {
        model: [
            ["Operating system", SystemInfo.osName],
            ["Based on", SystemInfo.baseDistro],
            ["Kernel", SystemInfo.kernel],
            ["Architecture", SystemInfo.architecture],
            ["Processor", SystemInfo.cpu],
            ["Memory", SystemInfo.memory],
            ["Host name", SystemInfo.hostname],
            ["User", SystemInfo.userName],
            ["Session", SystemInfo.liveSession ? "Live (changes are not installed)" : "Installed"]
        ]
        delegate: SettingRow {
            required property var modelData
            title: modelData[0]
            Text {
                text: modelData[1]
                color: Theme.accent
                font.family: Theme.monoFont
                font.pixelSize: Theme.fontNormal
            }
        }
    }
}
