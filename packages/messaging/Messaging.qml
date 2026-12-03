import QtQuick 2.12
import HelloOS.UI 1.0

Rectangle {
    property bool lightScreen: true     // SystemUI themes its icons black/white from this
    property string title: "Messaging"
    color: "#f2f2f2"
    TitleBar { text: parent.title }
    Text { anchors.centerIn: parent; text: parent.title + "\n(not written yet)"; horizontalAlignment: Text.AlignHCenter; color: "#777"; font.pixelSize: 20 }
}
