import QtQuick
import Mux

// Panel widget: CPU and RAM usage, each with a small history graph and the percentage.
Row {
    id: meter
    spacing: 14
    implicitHeight: 24

    component Gauge: Item {
        id: g
        property string label
        property int value: 0
        property var history: []
        width: 118
        height: 24
        onHistoryChanged: canvas.requestPaint()
        Text {
            id: lab
            anchors.verticalCenter: parent.verticalCenter
            text: g.label
            color: Theme.textDim
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontSmall
        }
        Canvas {
            id: canvas
            x: lab.width + 6
            width: 44
            height: 18
            anchors.verticalCenter: parent.verticalCenter
            renderTarget: Canvas.Image
            onPaint: {
                const c = getContext("2d")
                c.clearRect(0, 0, width, height)
                c.strokeStyle = Theme.accent
                c.fillStyle = Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                const h = g.history, n = h.length
                if (n < 2) return
                c.beginPath()
                c.moveTo(0, height)
                for (let i = 0; i < n; ++i)
                    c.lineTo(i * (width - 1) / (n - 1), height - 1 - (height - 2) * Math.min(100, h[i]) / 100)
                c.lineTo(width, height)
                c.closePath()
                c.fill()
                c.beginPath()
                for (let i = 0; i < n; ++i) {
                    const x = i * (width - 1) / (n - 1), y = height - 1 - (height - 2) * Math.min(100, h[i]) / 100
                    if (i === 0) c.moveTo(x, y); else c.lineTo(x, y)
                }
                c.lineWidth = 1
                c.stroke()
            }
        }
        Text {
            anchors.left: canvas.right
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: g.value + "%"
            color: g.value >= 90 ? Theme.danger : Theme.accent
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontSmall
        }
    }

    Gauge { label: "CPU"; value: SystemMonitor.cpuPercent; history: SystemMonitor.cpuHistory }
    Gauge { label: "RAM"; value: SystemMonitor.memPercent; history: SystemMonitor.memHistory }

    Accessible.role: Accessible.StaticText
    Accessible.name: "CPU " + SystemMonitor.cpuPercent + " percent, memory " + SystemMonitor.memPercent + " percent, "
                     + SystemMonitor.memUsedMb + " of " + SystemMonitor.memTotalMb + " megabytes"
}
