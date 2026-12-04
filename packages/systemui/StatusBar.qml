import QtQuick 2.12
import HelloOS.UI 1.0

// Main UI.
Item {
    id: root
    width: 480; height: 38
    z: 100

    property int battery: -1            // -1 = no battery (no battery detected)
    property bool charging: false
    property int wifi: -1               // -1 = no Wi-Fi connection (icon hidden), else 0..4
    property int cell: -1               // -1 = no modem / no reading ("null" icon), else 0..4
    readonly property color fg: "white"   // the bar is fully black, so its icons are always white
    // charging animation: loops the charge_anim frames from the current level up to full
    readonly property int animStart: Math.min(5, Math.floor(Math.max(0, battery) / 20))
    property int frame: animStart
    Timer {
        interval: 500; repeat: true
        running: root.charging && root.battery >= 0 && root.battery < 100
        onTriggered: root.frame = root.frame >= 5 ? root.animStart : root.frame + 1
        onRunningChanged: root.frame = root.animStart
    }
    property var notifications: []
    signal pulled(real y)
    signal released()

    function asset(n) { return pkgs.assetUrl("systemui", "assets/" + (n.indexOf(".") >= 0 ? n : n + ".png")) }
    function svg(n) { return pkgs.assetUrl("systemui", "assets/" + n + ".svg") }

    Rectangle { anchors.fill: parent; color: "black" }

    // left: one icon per notification
    Row {
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: root.notifications
            delegate: ThemedImage {
                tint: root.fg
                resource: "Notification icon (" + modelData.icon + ")"
                file: root.asset(modelData.icon)
            }
        }
    }

    // right: Wi-Fi, signal, battery, clock
    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4

        ThemedImage {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.wifi >= 0
            tint: root.fg
            mandatory: root.wifi >= 0
            resource: "Wi-Fi icon"
            file: root.wifi >= 0 ? root.asset("status_bar_wifi_" + Math.min(4, root.wifi)) : ""
        }
        ThemedImage {
            anchors.verticalCenter: parent.verticalCenter
            tint: root.fg
            resource: "Cell signal icon"
            file: root.asset(root.cell >= 0 ? "status_bar_signal_" + Math.min(4, root.cell) : "status_bar_signal_null")
        }
        SafeImage {                     // : Main Battery Icon (Charging, Normal)
            anchors.verticalCenter: parent.verticalCenter; width: 20; height: 36
            visible: root.battery >= 0
            mandatory: root.battery >= 0
            resource: "Battery icon"
            source: root.battery < 0 ? ""
                    : root.asset(root.charging && root.battery < 100
                                 ? "stat_sys_battery_charge_anim" + root.frame
                                 : "stat_sys_battery_" + Math.round(root.battery / 5) * 5)
        }
        SafeImage {                   // No Battery
            anchors.verticalCenter: parent.verticalCenter;  width: 22; height: 38
            visible: root.battery < 0
            width: 15; height: 20; sourceSize: Qt.size(60, 80)
            tint: root.fg
            mandatory: root.battery < 0
            resource: "No battery Detected"
            file: root.battery < 0 ? root.asset("stat_sys_battery_unknown") : ""
        }
        Text { id: clock; color: root.fg; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter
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
