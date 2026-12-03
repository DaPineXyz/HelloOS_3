import QtQuick 2.12
import HelloOS.UI 1.0

// Status bar: 38 px, black at 35% opacity. Icons are PNGs/SVGs from systemui.pkg, recoloured to the
// theme (white on dark screens, black on light ones). A missing icon draws nothing and raises an error
// dialog. Right side: Wi-Fi, signal, battery, clock.
Item {
    id: root
    width: 480; height: 38
    z: 100

    property int battery: -1            // -1 = no battery (device runs on external power)
    property bool charging: false
    property int wifi: -1               // -1 = no Wi-Fi connection (icon hidden), else 0..4
    property int cell: -1               // -1 = no modem / no reading ("null" icon), else 0..4
    property bool lightScreen: false    // true -> black icons
    readonly property color fg: lightScreen ? "black" : "white"
    property var notifications: []
    signal pulled(real y)
    signal released()

    function asset(n) { return pkgs.assetUrl("systemui", "assets/" + (n.indexOf(".") >= 0 ? n : n + ".png")) }
    function svg(n) { return pkgs.assetUrl("systemui", "assets/" + n + ".svg") }

    Rectangle { anchors.fill: parent; color: "#59000000" }       // black, 35%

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
        BatteryIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.battery >= 0
            fg: root.fg
            level: Math.max(0, root.battery)
            charging: root.charging
            perimeterSource: root.battery >= 0 ? root.svg("stat_sys_battery_perimeter") : ""
            boltSource: root.svg("stat_sys_battery_bolt")
            under5Source: root.svg("stat_sys_battery_under_5")
        }
        ThemedImage {                   // no battery: plugged in
            anchors.verticalCenter: parent.verticalCenter
            visible: root.battery < 0
            width: 15; height: 20; sourceSize: Qt.size(60, 80)
            tint: root.fg
            mandatory: root.battery < 0
            resource: "Plugged-in (no battery) icon"
            file: root.battery < 0 ? root.svg("status_bar_no_battery_pluged") : ""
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
