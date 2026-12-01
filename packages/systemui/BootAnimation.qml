import QtQuick 2.12

// HelloOS boot animation: shimmering wordmark over an orbiting ring. Fades out after ~3.5 s.
Rectangle {
    id: root
    anchors.fill: parent
    color: "black"
    z: 1000
    signal finished()

    Item {
        id: ring; width: 120; height: 120
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -60 }
        RotationAnimation on rotation { from: 0; to: 360; duration: 2200; loops: Animation.Infinite }
        Repeater {
            model: 10
            delegate: Rectangle {
                width: 12; height: 12; radius: 6; color: "#ffb000"
                opacity: (index + 1) / 10
                x: 54 + 48 * Math.cos(index * 0.5); y: 54 + 48 * Math.sin(index * 0.5)
                scale: 0.5 + index / 14
            }
        }
    }
    Text {
        id: word; text: "HelloOS"; color: "#ffb000"; font.pixelSize: 44; font.weight: Font.Light
        anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: 50 }
        SequentialAnimation on opacity { loops: Animation.Infinite
            NumberAnimation { from: 0.35; to: 1; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1; to: 0.35; duration: 900; easing.type: Easing.InOutSine } }
    }
    SequentialAnimation on opacity {
        running: true
        PauseAnimation { duration: 3500 }
        NumberAnimation { to: 0; duration: 500 }
        ScriptAction { script: { root.visible = false; root.finished() } }
    }
}
