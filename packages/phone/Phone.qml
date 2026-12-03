import QtQuick 2.12
import HelloOS.UI 1.0

Rectangle {
    property bool lightScreen: false     // SystemUI themes its icons black/white from this
    id: root
    property string title: "Phone"
    property string number: ""
    color: "#101010"

    function call() {
        if (number.length === 0) return
        if (!hw.hasModem())
            pkgs.reportError("", "No modem found", "Can't call " + number + ".\nNo cellular modem was detected on this device.")
        else
            pkgs.reportError("", "Telephony service missing", "A modem was found, but no telephony service (oFono) is running yet.\nCan't call " + number + ".")
    }

    TitleBar { id: tb; text: "Phone" }

    Text {
        id: disp
        anchors { top: tb.bottom; topMargin: 24; horizontalCenter: parent.horizontalCenter }
        text: root.number.length ? root.number : " "
        color: "white"; font.pixelSize: 40
    }

    Grid {
        id: pad
        anchors { top: tb.bottom; topMargin: 130; horizontalCenter: parent.horizontalCenter }
        columns: 3; spacing: 10
        Repeater {
            model: ["1","2","3","4","5","6","7","8","9","*","0","#"]
            delegate: Rectangle {
                width: 140; height: 72; radius: 6
                color: kma.pressed ? "#33b5e5" : "#2b2b2b"
                Text { anchors.centerIn: parent; text: modelData; color: "white"; font.pixelSize: 30 }
                MouseArea { id: kma; anchors.fill: parent; onClicked: root.number += modelData }
            }
        }
    }
    Row {
        anchors { top: pad.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        spacing: 10
        Rectangle { width: 215; height: 72; radius: 6; color: cm.pressed ? "#2a6a2a" : "#3f9b3f"
            Text { anchors.centerIn: parent; text: "Call"; color: "white"; font.pixelSize: 24 }
            MouseArea { id: cm; anchors.fill: parent; onClicked: root.call() } }
        Rectangle { width: 215; height: 72; radius: 6; color: dm.pressed ? "#555" : "#3a3a3a"
            Text { anchors.centerIn: parent; text: "⌫"; color: "white"; font.pixelSize: 28 }
            MouseArea { id: dm; anchors.fill: parent; onClicked: root.number = root.number.slice(0, -1) } }
    }
}
