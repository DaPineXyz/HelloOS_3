import QtQuick 2.12
import HelloOS.UI 1.0

// Notification shade + control panel in one pull-down: Wi-Fi / Bluetooth / Airplane tiles and a brightness slider on top,
// the notifications below. Built from Android 2.3.6 SystemUI PNGs (shade_bg, shade_header_background,
// shade_handlebar, btn_default_small_*, status_bar_item_background_*).
Item {
    id: root
    width: 480; height: 800
    z: 90
    property real openness: 0
    property var notifications: []
    signal clearAll()
    signal controlError(string what)

    // "Clear": rows fade and slide out to the right (bottom row first, 70 ms apart), then the list is emptied
    property bool clearing: false
    function startClear() {
        if (clearing || notifications.length === 0) return
        clearing = true
        clearTimer.interval = (notifications.length - 1) * 70 + 270
        clearTimer.restart()
    }
    Timer { id: clearTimer; onTriggered: { root.clearing = false; root.clearAll() } }

    y: -725 + openness * 725
    visible: openness > 0.001

    function asset(n) { return pkgs.assetUrl("systemui", "assets/" + (n.indexOf(".") >= 0 ? n : n + ".png")) }
    function close() { settleAnim.to = 0; settleAnim.restart() }
    function settle() { settleAnim.to = openness > 0.3 ? 1 : 0; settleAnim.restart() }
    NumberAnimation { id: settleAnim; target: root; property: "openness"; duration: 180; easing.type: Easing.OutQuad }

    Rectangle { anchors.fill: parent; color: "#cc000000" }

    Item {
        id: panel
        width: parent.width; height: 725
        anchors.top: parent.top

        SafeImage { anchors.fill: parent; resource: "Notification panel background"; source: root.asset("shade_bg"); fillMode: Image.Stretch }

        Column {
            anchors { fill: parent; topMargin: 38 }
            ControlPanel {                       // control panel, fused with the notifications
                width: parent.width
                shown: root.visible
                onControlError: root.controlError(what)
            }
            // header
            Item { width: parent.width; height: 48
                SafePatch { anchors.fill: parent; resource: "Notification panel header"; source: root.asset("shade_header_background"); border { top: 20; bottom: 20 } }
                Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; color: "white"; font.pixelSize: 15 }
                Item { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 100; height: 38
                    SafePatch { anchors.fill: parent; resource: "Clear button"
                        source: root.asset(cma.pressed ? "btn_default_small_pressed" : "btn_default_small_normal")
                        border { left: 8; top: 8; right: 8; bottom: 12 } }
                    Text { anchors.centerIn: parent; text: "Clear"; color: "black"; font.pixelSize: 14 }
                    MouseArea { id: cma; anchors.fill: parent; onClicked: root.startClear() } }
            }
            Repeater {
                model: root.notifications
                delegate: Item {
                    id: rowItem
                    width: panel.width; height: 64
                    property real out: 0
                    x: out * panel.width; opacity: 1 - out
                    SequentialAnimation {
                        id: outAnim
                        PauseAnimation { duration: (root.notifications.length - 1 - index) * 70 }
                        NumberAnimation { target: rowItem; property: "out"; to: 1; duration: 250; easing.type: Easing.InQuad }
                    }
                    Connections { target: root; onClearingChanged: if (root.clearing) outAnim.start() }
                    SafePatch { anchors.fill: parent; resource: "Notification row background"
                        source: root.asset(nma.pressed ? "status_bar_item_background_pressed" : "status_bar_item_background_normal")
                        border { top: 20; bottom: 20 } }
                    SafeImage { x: 10; y: 14; width: 36; height: 36; fillMode: Image.PreserveAspectFit
                        resource: "Notification icon (" + modelData.icon + ")"
                        source: root.asset(modelData.icon) }
                    Text { x: 58; y: 10; text: modelData.title; color: "black"; font.pixelSize: 16; font.bold: true; width: 330; elide: Text.ElideRight }
                    Text { x: 58; y: 34; text: modelData.text; color: "#444"; font.pixelSize: 13; width: 330; elide: Text.ElideRight }
                    Text { anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 12 } text: modelData.time; color: "#666"; font.pixelSize: 12 }
                    MouseArea { id: nma; anchors.fill: parent }
                }
            }
        }

        // drag handle (PNG includes the grip)
        SafePatch {
            anchors.bottom: parent.bottom; width: parent.width; height: 38
            resource: "Notification panel handle"; source: root.asset("shade_handlebar"); border { left: 21; right: 21 }
            MouseArea {
                anchors.fill: parent
                onPositionChanged: if (pressed) root.openness = Math.max(0, Math.min(1, (mapToItem(root.parent, mouse.x, mouse.y).y) / 725))
                onReleased: root.settle()
            }
        }
    }
}
