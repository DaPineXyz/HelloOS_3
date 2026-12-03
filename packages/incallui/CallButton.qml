import QtQuick 2.12
import HelloOS.UI 1.0

// Text button on one of this package's PNGs: `skin` = "green" | "red" | "grey" | "grey_on".
Item {
    id: root
    property string text: ""
    property string skin: "grey"
    signal clicked()
    width: 200; height: 64
    SafePatch {
        anchors.fill: parent
        resource: "In-call button (incallui/assets/btn_" + root.skin + ".png)"
        source: Qt.resolvedUrl("assets/btn_" + root.skin + ".png")
        border { left: 24; right: 24; top: 24; bottom: 24 }
        opacity: ma.pressed ? 0.7 : 1
    }
    Text { anchors.centerIn: parent; text: root.text; color: "white"; font.pixelSize: 24 }
    MouseArea { id: ma; anchors.fill: parent; onClicked: root.clicked() }
}
