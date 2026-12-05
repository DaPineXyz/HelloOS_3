import QtQuick 2.12
import HelloOS.UI 1.0

// The control panel part of the pull-down (above the notifications): Wi-Fi / Bluetooth / Airplane tiles
// (rfkill) and a brightness slider (/sys/class/backlight). Tiles say "Unavailable" and the slider is hidden when
// the device has no such hardware. The shade sets `shown` so the states are re-read every time it opens.
Item {
    id: root
    width: 480; height: 146
    property bool shown: false
    signal controlError(string what)

    property int wifi: -1; property int bt: -1; property int air: -1; property int bright: -1
    function refresh() { wifi = hw.radioState("wifi"); bt = hw.radioState("bluetooth"); air = hw.airplane(); bright = hw.brightness() }
    Component.onCompleted: refresh()
    onShownChanged: if (shown) refresh()

    Row {
        x: 10; y: 10; spacing: 10
        Repeater {
            model: [ { k: "wifi", t: "Wi\u2011Fi" }, { k: "bluetooth", t: "Bluetooth" }, { k: "air", t: "Airplane mode" } ]
            delegate: Item {
                width: 148; height: 66
                readonly property int st: modelData.k === "wifi" ? root.wifi : modelData.k === "bluetooth" ? root.bt : root.air
                readonly property bool avail: st >= 0
                readonly property bool isOn: st === 1
                opacity: avail ? 1 : 0.4
                Rectangle { anchors.fill: parent; radius: 6; color: parent.isOn ? Style.accent : Style.tileOff; border.color: "#222222"
                            Rectangle { anchors.fill: parent; radius: 6; color: "white"; opacity: tma.pressed ? 0.25 : 0 } }
                Text { x: 10; y: 10; width: parent.width - 20; text: modelData.t; font.pixelSize: 18; font.bold: true; elide: Text.ElideRight
                       color: parent.isOn ? "black" : Style.textPrimary }
                Text { x: 10; y: 38; text: parent.avail ? (parent.isOn ? "On" : "Off") : "Unavailable"; font.pixelSize: 15
                       color: parent.isOn ? "#222222" : Style.textSecondary }
                MouseArea {
                    id: tma; anchors.fill: parent; enabled: parent.avail
                    onClicked: {
                        var ok = modelData.k === "air" ? hw.setAirplane(!parent.isOn) : hw.setRadio(modelData.k, !parent.isOn)
                        if (!ok) root.controlError(modelData.t)
                        root.refresh()
                    }
                }
            }
        }
    }

    Text { x: 12; y: 90; text: root.bright >= 0 ? "Brightness" : "Brightness: no backlight on this device"
           color: root.bright >= 0 ? Style.textPrimary : "#999999"; font.pixelSize: 15 }
    Item {
        x: 12; y: 112; width: parent.width - 24; height: 26; visible: root.bright >= 0
        Rectangle { y: 9; width: parent.width; height: 8; radius: 4; color: "#222222"; border.color: "#555555" }
        Rectangle { y: 9; width: parent.width * root.bright / 100; height: 8; radius: 4; color: Style.accent }
        Rectangle { x: parent.width * root.bright / 100 - 11; y: 2; width: 22; height: 22; radius: 11; color: "white"; border.color: "#888888" }
        MouseArea {
            anchors.fill: parent
            function setFrom(mx) {
                var v = Math.max(5, Math.min(100, Math.round(mx / width * 100)))
                if (hw.setBrightness(v)) root.bright = v; else root.controlError("brightness")
            }
            onPressed: setFrom(mouse.x)
            onPositionChanged: if (pressed) setFrom(mouse.x)
        }
    }
}
