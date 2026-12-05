import QtQuick 2.12
import HelloOS.UI 1.0

// Status bar: 38 px, fully black. Icons are drawn as-is from systemui.pkg (PNG/SVG, not recoloured).
// A missing icon draws nothing and raises an error dialog. Right side: Wi-Fi, signal, battery, clock.
Item {
    id: root
    width: 480; height: 38
    z: 100

    property int battery: -1            // -1 = no battery (no battery detected)
    property bool charging: false
    property int wifi: -1               // -1 = no Wi-Fi connection (icon hidden), else 0..4
    property int cell: -1               // -1 = no modem / no reading ("null" icon), else 0..4
    property bool dataConnected: true   // true -> the coloured "_fully" Wi-Fi / signal art (levels that have it)
    readonly property color fg: "white"   // the bar is fully black, so its icons are always white
    // charging animation: loops the charge_anim frames from the current level up to full
    readonly property int animStart: Math.max(1, Math.min(5, Math.floor(Math.max(0, battery) / 20)))   // art has charge_anim1..5 (no 0)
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
    // Wi-Fi art: stat_sys_wifi_signal_N(.png); N>=1 also has a coloured _fully variant
    function wifiFile() {
        var l = Math.max(0, Math.min(4, wifi))
        return asset("stat_sys_wifi_signal_" + l + (dataConnected && l >= 1 ? "_fully" : ""))
    }
    // signal art: stat_sys_signal_N(_fully).svg, or stat_sys_signal_null.png when there is no modem / reading
    function cellFile() {
        if (cell < 0) return asset("stat_sys_signal_null")
        return asset("stat_sys_signal_" + Math.min(4, cell) + (dataConnected ? "_fully" : "") + ".svg")
    }

    Rectangle { anchors.fill: parent; color: Style.statusBar }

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

        SafeImage {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.wifi >= 0
            mandatory: root.wifi >= 0
            resource: "Wi-Fi icon"
            source: root.wifi >= 0 ? root.wifiFile() : ""
        }
        SafeImage {                     // signal bars are SVGs (rendered 2x so they stay sharp), "null" is a PNG
            anchors.verticalCenter: parent.verticalCenter
            width: root.cell >= 0 ? 28 : 29; height: 38
            sourceSize: root.cell >= 0 ? Qt.size(56, 76) : Qt.size(0, 0)
            resource: "Cell signal icon"
            source: root.cellFile()
        }
        SafeImage {                     // battery: 0-100% icons; charge_anim frames loop while charging
            anchors.verticalCenter: parent.verticalCenter; width: 20; height: 36
            visible: root.battery >= 0
            mandatory: root.battery >= 0
            resource: "Battery icon"
            source: root.battery < 0 ? ""
                    : root.asset(root.charging && root.battery < 100
                                 ? "stat_sys_battery_charge_anim" + root.frame
                                 : "stat_sys_battery_" + Math.round(root.battery / 5) * 5)
        }
        SafeImage {                     // no battery detected
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 38
            visible: root.battery < 0
            mandatory: root.battery < 0
            resource: "No battery icon"
            source: root.battery < 0 ? root.asset("stat_sys_battery_unknown") : ""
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
