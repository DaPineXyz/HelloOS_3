import QtQuick 2.12
import HelloOS.UI 1.0

// Status bar: 38 px, fully black (100% opaque). Icons are PNGs/SVGs from systemui.pkg, drawn as-is (no recolouring):
// Wi-Fi/signal use the stat_sys_* art, the plugged-in and USB icons are white SVGs. A missing icon draws nothing and
// raises an error dialog. Right side: Wi-Fi, signal, battery, clock.
Item {
    id: root
    width: 480; height: 38
    z: 100

    property int battery: -1            // -1 = no battery (device runs on external power)
    property bool charging: false
    property int wifi: -1               // -1 = no Wi-Fi connection (icon hidden), else 0..4
    property int cell: -1               // -1 = no modem / no reading ("null" icon), else 0..4
    readonly property color fg: "white"   // clock text colour (the bar is always black)
    property bool dataConnected: true     // true: coloured "_fully" Wi-Fi/signal art, false: the plain grey art
    readonly property string conn: dataConnected ? "_fully" : ""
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

        SafeImage {                     // Wi-Fi: stat_sys_wifi_signal_0..4[_fully].png (level 0 has no _fully art)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.wifi >= 0
            mandatory: root.wifi >= 0
            resource: "Wi-Fi icon"
            source: root.wifi < 0 ? ""
                    : root.asset("stat_sys_wifi_signal_" + Math.min(4, root.wifi) + (root.wifi > 0 ? root.conn : "") + ".png")
        }
        SafeImage {                     // signal: stat_sys_signal_0..4[_fully].svg, stat_sys_signal_null.png when there is no modem
            anchors.verticalCenter: parent.verticalCenter
            resource: "Cell signal icon"
            source: root.cell >= 0 ? root.svg("stat_sys_signal_" + Math.min(4, root.cell) + root.conn)
                                   : root.asset("stat_sys_signal_null.png")
        }
        SafeImage {                     // battery: stat_sys_battery_0..100.svg (steps of 5), charge_anim0..5.svg loop while charging
            anchors.verticalCenter: parent.verticalCenter
            visible: root.battery >= 0
            mandatory: root.battery >= 0
            resource: "Battery icon"
            source: root.battery < 0 ? ""
                    : root.svg(root.charging && root.battery < 100
                               ? "stat_sys_battery_charge_anim" + root.frame
                               : "stat_sys_battery_" + Math.round(root.battery / 5) * 5)
        }
        SafeImage {                     // no battery: plugged in (white SVG)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.battery < 0
            width: 15; height: 20; sourceSize: Qt.size(60, 80)
            mandatory: root.battery < 0
            resource: "Plugged-in (no battery) icon"
            source: root.battery < 0 ? root.svg("status_bar_no_battery_pluged") : ""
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
