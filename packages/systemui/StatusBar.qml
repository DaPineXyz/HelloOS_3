import QtQuick 2.12
import HelloOS.UI 1.0

// Gingerbread-style status bar (38 px = 25 dp at hdpi, so the 38 px hdpi icons fit). The background and
// every icon are PNGs from systemui.pkg; if one is missing nothing is drawn in its place and an error
// dialog is raised. Right side order is Gingerbread's: Wi-Fi, signal, battery, clock.
Item {
    id: root
    width: 480; height: 38
    z: 100

    property int battery: -1            // -1 = no battery (device runs on external power)
    property var notifications: []
    signal pulled(real y)
    signal released()

    function asset(n) { return pkgs.assetUrl("systemui", "assets/" + n + ".png") }

    SafePatch {
        anchors.fill: parent
        resource: "Status bar background"
        source: root.asset("statusbar_background")
    }

    // left: one icon per notification
    Row {
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: root.notifications
            delegate: SafeImage {
                resource: "Notification icon (" + modelData.icon + ")"
                source: root.asset(modelData.icon)
            }
        }
    }

    // right: Wi-Fi, signal, battery, clock
    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4

        SafeImage { anchors.verticalCenter: parent.verticalCenter; resource: "Wi-Fi icon"; source: root.asset("stat_sys_wifi_signal_4_fully") }
        SafeImage { anchors.verticalCenter: parent.verticalCenter; resource: "Cell signal icon"; source: root.asset("stat_sys_signal_4") }
        // battery: real level, or the plugged-in icon when the device has no battery
        SafeImage {
            anchors.verticalCenter: parent.verticalCenter
            resource: root.battery >= 0 ? "Battery icon" : "Plugged-in (no battery) icon"
            source: root.battery >= 0
                ? root.asset("stat_sys_battery_" + Math.round(root.battery / 5) * 5)
                : root.asset("stat_sys_battery_plugged_no_battery")
        }
        Text { id: clock; color: "white"; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter
            Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true
                onTriggered: clock.text = Qt.formatTime(new Date(), "h:mm AP") } }
    }

    // pull-down gesture
    MouseArea {
        anchors.fill: parent
        onPositionChanged: if (pressed) root.pulled(mapToItem(root.parent, mouse.x, mouse.y).y)
        onReleased: root.released()
    }
}
