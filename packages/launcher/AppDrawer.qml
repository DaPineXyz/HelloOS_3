import QtQuick 2.12

Item {
    id: root
    width: 480; height: 714
    property bool open: false
    property var apps: []
    signal launch(string appId)

    y: open ? 0 : height
    visible: y < height
    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

    Rectangle { anchors.fill: parent; color: "black" }
    GridView {
        anchors { fill: parent; topMargin: 16 }
        cellWidth: 120; cellHeight: 112
        model: root.apps
        delegate: Item {
            width: 120; height: 112
            AppIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                label: modelData.name
                iconUrl: modelData.iconUrl
                onClicked: root.launch(modelData.id)
            }
        }
    }
}
