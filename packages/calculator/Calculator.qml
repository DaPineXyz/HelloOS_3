import QtQuick 2.12
import HelloOS.UI 1.0

Rectangle {
    property bool lightScreen: false     // SystemUI themes its icons black/white from this
    id: root
    property string title: "Calculator"
    color: "#101010"

    property double acc: 0
    property string op: ""
    property string cur: "0"
    property bool fresh: true

    function digit(d) { if (fresh || cur === "0") { cur = d; fresh = false } else cur += d }
    function dot() { if (fresh) { cur = "0."; fresh = false } else if (cur.indexOf(".") < 0) cur += "." }
    function compute() {
        var b = parseFloat(cur), r = b
        if (op === "+") r = acc + b
        else if (op === "−") r = acc - b
        else if (op === "×") r = acc * b
        else if (op === "÷") r = acc / b
        cur = isFinite(r) ? String(parseFloat(r.toPrecision(10))) : "Error"
    }
    function setOp(o) { if (op !== "" && !fresh) compute(); acc = parseFloat(cur); if (isNaN(acc)) acc = 0; op = o; fresh = true }
    function equals() { if (op !== "") { compute(); op = ""; fresh = true } }
    function clear() { cur = "0"; acc = 0; op = ""; fresh = true }
    function press(k) {
        if (k >= "0" && k <= "9") digit(k)
        else if (k === ".") dot()
        else if (k === "=") equals()
        else setOp(k)
    }

    TitleBar { id: tb; text: "Calculator" }
    Rectangle {
        id: screenBox
        anchors { top: tb.bottom; left: parent.left; right: parent.right; margins: 10 }
        height: 110; color: "#c5d8a4"; radius: 4
        Text { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            text: root.cur; color: "#1b2a10"; font.pixelSize: 48; elide: Text.ElideLeft; width: parent.width - 24; horizontalAlignment: Text.AlignRight }
    }
    Rectangle {
        id: clr
        anchors { top: screenBox.bottom; topMargin: 10; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
        height: 60; radius: 6; color: cma.pressed ? "#aa3322" : "#c44a3a"
        Text { anchors.centerIn: parent; text: "C"; color: "white"; font.pixelSize: 26 }
        MouseArea { id: cma; anchors.fill: parent; onClicked: root.clear() }
    }
    Grid {
        anchors { top: clr.bottom; topMargin: 10; horizontalCenter: parent.horizontalCenter }
        columns: 4; spacing: 8
        Repeater {
            model: ["7","8","9","÷","4","5","6","×","1","2","3","−","0",".","=","+"]
            delegate: Rectangle {
                width: 110; height: 82; radius: 6
                property bool isOp: "÷×−+=".indexOf(modelData) >= 0
                color: bma.pressed ? "#33b5e5" : (isOp ? "#555a60" : "#2b2b2b")
                Text { anchors.centerIn: parent; text: modelData; color: "white"; font.pixelSize: 30 }
                MouseArea { id: bma; anchors.fill: parent; onClicked: root.press(modelData) }
            }
        }
    }
}
