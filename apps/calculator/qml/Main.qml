import QtQuick
import QtQuick.Window
import Mux

Window {
    id: win

    width: 430
    height: 600
    minimumWidth: 340
    minimumHeight: 500
    visible: true
    title: "Calculator"
    color: Theme.windowFill

    property string expression: ""
    property string display: "0"
    property real accumulator: 0
    property string pending: ""
    property bool fresh: true
    property real memory: 0

    function fmt(x) {
        if (!isFinite(x)) return "Error"
        return String(parseFloat(x.toPrecision(12)))
    }
    function apply(a, op, b) {
        switch (op) {
        case "+": return a + b
        case "−": return a - b
        case "×": return a * b
        case "÷": return b === 0 ? NaN : a / b
        }
        return b
    }
    function digit(d) {
        if (display === "Error") clearAll()
        if (fresh) { display = d; fresh = false }
        else display = (display === "0") ? d : display + d
    }
    function dot() {
        if (fresh) { display = "0."; fresh = false }
        else if (display.indexOf(".") < 0) display += "."
    }
    function operate(o) {
        const cur = parseFloat(display)
        if (isNaN(cur)) return
        if (pending !== "" && !fresh) {
            accumulator = apply(accumulator, pending, cur)
            display = fmt(accumulator)
        } else if (pending === "") {
            accumulator = cur
        }
        pending = o
        fresh = true
        expression = fmt(accumulator) + " " + o
    }
    function equals() {
        if (pending === "") return
        const cur = parseFloat(display)
        const result = apply(accumulator, pending, cur)
        expression = fmt(accumulator) + " " + pending + " " + fmt(cur)
        display = fmt(result)
        accumulator = result
        pending = ""
        fresh = true
    }
    function clearAll() {
        display = "0"; expression = ""; accumulator = 0; pending = ""; fresh = true
    }
    function negate() {
        const v = parseFloat(display)
        if (!isNaN(v) && v !== 0) display = fmt(-v)
    }
    function percent() {
        const v = parseFloat(display)
        if (!isNaN(v)) { display = fmt(v / 100); fresh = true }
    }
    function backspace() {
        if (fresh || display === "Error") return
        display = display.length > 1 ? display.slice(0, -1) : "0"
        if (display === "-") display = "0"
    }
    function memoryOp(k) {
        const v = parseFloat(display)
        switch (k) {
        case "MC": memory = 0; break
        case "MR": display = fmt(memory); fresh = true; break
        case "M+": if (!isNaN(v)) memory += v; break
        case "M-": if (!isNaN(v)) memory -= v; break
        case "MS": if (!isNaN(v)) memory = v; break
        }
    }
    function press(key) {
        if (/^[0-9]$/.test(key)) digit(key)
        else if (key === ".") dot()
        else if (key === "C") clearAll()
        else if (key === "±") negate()
        else if (key === "%") percent()
        else if (key === "=") equals()
        else operate(key)
    }

    readonly property var rows: [
        ["C", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"],
        ["0:2", ".", "="]
    ]

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => {
            if (e.text >= "0" && e.text <= "9" && e.text.length === 1) win.digit(e.text)
            else if (e.text === "." || e.text === ",") win.dot()
            else if (e.text === "+") win.operate("+")
            else if (e.text === "-") win.operate("−")
            else if (e.text === "*") win.operate("×")
            else if (e.text === "/") win.operate("÷")
            else if (e.text === "%") win.percent()
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.text === "=") win.equals()
            else if (e.key === Qt.Key_Backspace) win.backspace()
            else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Delete) win.clearAll()
            else return
            e.accepted = true
        }

        HudFrame {
            id: frame
            anchors.fill: parent
            anchors.margins: 10
            cut: 14
            fillColor: Theme.panelFill

            Column {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                Item {
                    width: parent.width
                    height: 96
                    Text {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        text: win.expression
                        color: Theme.textDim
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.fontNormal
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: win.display
                        color: Theme.accent
                        font.family: Theme.displayFont
                        font.pixelSize: win.display.length > 11 ? 30 : 46
                        fontSizeMode: Text.HorizontalFit
                        width: parent.width
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Row {
                    spacing: 6
                    Repeater {
                        model: ["MC", "MR", "M+", "M-", "MS"]
                        delegate: HudButton {
                            required property string modelData
                            width: (frame.width - 32 - 6 * 4) / 5
                            height: 36
                            cut: 5
                            text: modelData
                            onClicked: win.memoryOp(modelData)
                        }
                    }
                }

                Column {
                    id: pad
                    spacing: 6
                    width: parent.width
                    readonly property real unit: (width - 6 * 3) / 4
                    Repeater {
                        model: win.rows
                        delegate: Row {
                            id: keyRow
                            required property var modelData
                            spacing: 6
                            Repeater {
                                model: keyRow.modelData
                                delegate: HudButton {
                                    required property string modelData
                                    readonly property var parts: modelData.split(":")
                                    readonly property int span: parts.length > 1 ? parseInt(parts[1]) : 1
                                    width: pad.unit * span + 6 * (span - 1)
                                    height: (frame.height - 32 - 96 - 36 - 12 * 3 - 6 * 4) / 5
                                    cut: 7
                                    text: parts[0]
                                    primary: parts[0] === "="
                                    onClicked: win.press(parts[0])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
