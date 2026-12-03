import QtQuick 2.12
import HelloOS.UI 1.0

//Battery Icon Loader in systemui.pkg:
//   stat_sys_battery_perimeter.svg Main Battery Icon used for perimeter and fill mask
//   stat_sys_battery_bolt.svg  charg symbol
//   stat_sys_battery_under_5.svg     "!" Main Symbol displayed when the battery level reaches below 5%
// No shaders: the fill is a plain clip, so it also works with Qt's software renderer.
Item {
    id: root
    width: 22; height: 38

    property int level: 100          // 0..100
    property bool charging: false
    property string perimeterSource: ""
    property string boltSource: ""
    property string under5Source: ""
    property color fg: "white"       // theme colour: white on dark screens, black on light ones
    readonly property color glyphColor: fg === "#ffffff" || String(fg) === "white" ? "black" : "white"

    // The perimeter's body spans y = 5..35 of the 38 px canvas, the terminal y = 2..5.
    readonly property real frac: Math.max(0, Math.min(1, level / 100))
    readonly property real fillTop: frac >= 1 ? 0 : 35 - 30 * frac    // 100% lights the terminal too
    readonly property bool showUnder5: !charging && level <= 5

    BatteryGlyph {
        opacity: 0.4
        tint: root.fg
        mandatory: root.visible
        resource: "Battery perimeter icon"
        file: root.perimeterSource
    }
    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.height - root.fillTop
        clip: true
        BatteryGlyph {
            anchors.bottom: parent.bottom
            tint: root.fg
            mandatory: root.visible
            resource: "Battery perimeter icon"
            file: root.perimeterSource
        }
    }
    BatteryGlyph {
        visible: root.charging
        tint: root.glyphColor
        resource: "Battery charging icon"
        mandatory: root.charging
        file: root.charging ? root.boltSource : ""
    }
    BatteryGlyph {
        visible: root.showUnder5
        tint: root.glyphColor
        resource: "Battery low icon"
        mandatory: root.showUnder5
        file: root.showUnder5 ? root.under5Source : ""
    }
}
