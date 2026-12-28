import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtMultimedia
import Mux

Window {
    id: win
    width: 900
    height: 640
    minimumWidth: 360
    minimumHeight: 320
    visible: true
    color: Theme.windowFill
    title: "Camera"

    readonly property string photoDir: FileOps.homePath() + "/Pictures/Camera"
    property string message: ""

    MediaDevices { id: devices }
    property int camIndex: 0
    readonly property var cams: devices.videoInputs

    Proc { id: mk }
    Component.onCompleted: mk.run("mkdir", ["-p", win.photoDir])

    CaptureSession {
        id: session
        camera: Camera {
            id: cam
            active: win.cams.length > 0
            cameraDevice: win.cams.length > 0 ? win.cams[Math.min(win.camIndex, win.cams.length - 1)] : devices.defaultVideoInput
        }
        imageCapture: ImageCapture {
            id: shot
            onImageSaved: (id, path) => win.message = "Saved " + path
            onErrorOccurred: (id, err, text) => win.message = "Could not save photo: " + text
        }
        videoOutput: preview
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        HudFrame {
            Layout.fillWidth: true
            Layout.fillHeight: true
            VideoOutput {
                id: preview
                anchors.fill: parent
                anchors.margins: 6
                fillMode: VideoOutput.PreserveAspectFit
            }
            Text {
                visible: win.cams.length === 0
                anchors.centerIn: parent
                width: parent.width - 40
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "No camera found.\nConnect a webcam or check that the laptop camera is not disabled in the firmware."
                color: Theme.textDim
                font.family: Theme.uiFont
                font.pixelSize: Theme.fontNormal
            }
            Text {
                visible: cam.error !== Camera.NoError
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.margins: 12
                text: "Camera error: " + cam.errorString
                color: Theme.danger
                font.family: Theme.uiFont
                font.pixelSize: Theme.fontSmall
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            HudButton {
                text: "Take photo"
                iconName: "camera"
                primary: true
                enabled: win.cams.length > 0 && cam.active
                onClicked: shot.captureToFile(win.photoDir + "/photo-" + Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss") + ".jpg")
            }
            HudButton {
                text: "Switch camera"
                visible: win.cams.length > 1
                onClicked: win.camIndex = (win.camIndex + 1) % win.cams.length
            }
            HudButton {
                text: "Open photos"
                onClicked: ProcessLauncher.openFolder(win.photoDir)
            }
            Item { Layout.fillWidth: true }
            Text {
                text: win.message
                elide: Text.ElideMiddle
                Layout.maximumWidth: win.width * 0.5
                color: Theme.textDim
                font.family: Theme.uiFont
                font.pixelSize: Theme.fontSmall
            }
        }
    }
}
