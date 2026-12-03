import QtQuick 2.12
import HelloOS.UI 1.0

// Lock screen (part of SystemUI): time + date, slide the handle up to unlock. The button is text on
// systemui.pkg's own PNGs (assets/lock_btn_pill.png, assets/ic_lock_handle.png). The status bar stays on top.
Item {
    id: root
    width: 480; height: 800
    signal unlock()
    property bool lightScreen: false

    Rectangle { anchors.fill: parent; color: "#0d1117" }
    MouseArea { anchors.fill: parent }          // swallow touches so nothing underneath reacts

    Column {
        y: 120; width: parent.width; spacing: 4
        Text { id: time; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: "white"; font.pixelSize: 96; font.weight: Font.Light }
        Text { id: date; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: "#bbbbbb"; font.pixelSize: 24 }
    }
    Timer {
        interval: 1000; running: root.visible; repeat: true; triggeredOnStart: true
        onTriggered: { var d = new Date(); time.text = Qt.formatTime(d, "h:mm"); date.text = Qt.formatDate(d, "dddd, MMMM d") }
    }

    // slide up to unlock
    Item {
        id: track
        x: 192; y: 470; width: 96; height: 220
        Text { y: -34; x: -80; width: 256; horizontalAlignment: Text.AlignHCenter; text: "Slide up to unlock"; color: "#bbbbbb"; font.pixelSize: 20
               opacity: 1 - Math.min(1, (track.height - 96 - handle.y) / 120) }
        SafeImage {
            id: handle
            y: parent.height - 96; width: 96; height: 96; smooth: true
            resource: "Lock handle (systemui/assets/ic_lock_handle.png)"
            source: Qt.resolvedUrl("assets/ic_lock_handle.png")
            scale: hma.pressed ? 1.1 : 1
            MouseArea {
                id: hma; anchors.fill: parent
                drag.target: handle; drag.axis: Drag.YAxis; drag.minimumY: 0; drag.maximumY: track.height - 96
                onReleased: if (handle.y < 60) root.unlock(); else back.start()
            }
            NumberAnimation { id: back; target: handle; property: "y"; to: track.height - 96; duration: 150 }
        }
    }

    // text button (alternative for mouse / keyboard use)
    Item {
        x: 140; y: 716; width: 200; height: 52
        SafePatch {
            anchors.fill: parent
            resource: "Lock screen button background"
            source: Qt.resolvedUrl("assets/lock_btn_pill.png")
            border { left: 24; right: 24; top: 24; bottom: 24 }
            opacity: bma.pressed ? 0.6 : 1
        }
        Text { anchors.centerIn: parent; text: "Unlock"; color: "white"; font.pixelSize: 22 }
        MouseArea { id: bma; anchors.fill: parent; onClicked: root.unlock() }
    }
}
