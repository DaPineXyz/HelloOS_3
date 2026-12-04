import QtQuick 2.12
import HelloOS.UI 1.0

// Recent apps: newest first. Every card has the app's icon + name on top and a snapshot of the app below.
// Tap = open, swipe sideways = dismiss.
Item {
    id: root
    property var tasks: []              // [{ id, name, iconUrl, snap }]
    signal chosen(string appId)
    signal dismissed(string appId)

    Rectangle { anchors.fill: parent; color: "#f0000000" }
    Text { visible: root.tasks.length === 0; anchors.centerIn: parent; text: "No recent apps"; color: "#bbbbbb"; font.pixelSize: 24 }

    ListView {
        anchors { fill: parent; topMargin: 16; bottomMargin: 16 }
        clip: true; spacing: 20
        model: root.tasks
        delegate: Item {
            width: ListView.view.width; height: 330
            Item {
                id: card
                x: 40; width: 400; height: parent.height
                opacity: 1 - Math.min(1, Math.abs(x - 40) / 320)
                Row {
                    height: 56; spacing: 12
                    AppIconImage { width: 44; height: 44; anchors.verticalCenter: parent.verticalCenter; source: modelData.iconUrl }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: "white"; font.pixelSize: 22 }
                }
                Rectangle {
                    y: 62; width: parent.width; height: 260; color: "#222222"; border.color: "#555555"; clip: true
                    Image {
                        anchors.fill: parent; visible: modelData && modelData.snap !== ""
                        source: modelData && modelData.snap ? modelData.snap : ""; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    drag.target: card; drag.axis: Drag.XAxis
                    onClicked: root.chosen(modelData.id)
                    onReleased: if (Math.abs(card.x - 40) > 140) root.dismissed(modelData.id); else back.start()
                }
                NumberAnimation { id: back; target: card; property: "x"; to: 40; duration: 120 }
            }
        }
    }
}
