import QtQuick 2.12
import HelloOS.UI 1.0

// An app icon is the PNG from the app's package. No icon -> the framework's def_icon.png (no dialog).
Item {
    id: root
    width: 96; height: 96
    property string label: ""
    property string iconUrl: ""
    property string iconName: label       // used in the error dialog
    property bool showLabel: true
    signal clicked()

    AppIconImage {
        id: pic
        width: 72; height: 72
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        source: root.iconUrl
        scale: ma.pressed ? 0.92 : 1
    }
    Text {
        visible: root.showLabel
        anchors { top: parent.top; topMargin: 76; horizontalCenter: parent.horizontalCenter }
        text: root.label; color: "white"; font.pixelSize: 13
        style: Text.Outline; styleColor: "#aa000000"
    }
    MouseArea { id: ma; anchors.fill: parent; onClicked: root.clicked() }
}
