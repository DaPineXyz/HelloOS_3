import QtQuick 2.12

// Plain button used by DevTest. `active` marks the currently selected choice.
Rectangle {
    id: root
    property string text: ""
    property bool active: false
    signal clicked()
    height: 64; radius: 6
    color: ma.pressed ? "#fea50e" : (active ? "#4f8a1e" : "#555555")
    border { width: 1; color: "#222222" }
    Text {
        anchors.centerIn: parent; width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        text: root.text; color: ma.pressed ? "black" : "white"
        font.pixelSize: 24; font.bold: root.active
        fontSizeMode: Text.Fit; minimumPixelSize: 12
    }
    MouseArea { id: ma; anchors.fill: parent; onClicked: root.clicked() }
}
