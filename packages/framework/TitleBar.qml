import QtQuick 2.12

// Gingerbread app title bar: title_bar_tall.9.png from Android 2.3.6, white bold title.
Item {
    property string text: ""
    width: 480; height: 44
    SafePatch {
        anchors.fill: parent
        resource: "Title bar background"
        source: Qt.resolvedUrl("assets/title_bar_tall.png")
        border { top: 12; bottom: 12 }
    }
    Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: parent.text; color: "white"; font.pixelSize: 20; font.bold: true }
}
