import QtQuick 2.12

// Modal dialog in the Android 2.3.6 AlertDialog style. Frame, buttons, divider and icons are
// PNGs from Android 2.3.6 (framework/assets). Opens/closes with 2.3.6's dialog_enter/dialog_exit
// (scale 0.9 <-> 1.0 + fade, 200 ms). Fills its parent; set `shown: true` to display it.
// error: true uses the alert icon, otherwise the info icon.
Item {
    id: root
    anchors.fill: parent
    z: 2000
    visible: shown || exitAnim.running

    property bool shown: false
    property bool error: false
    property string title: ""
    property string message: ""
    property var buttons: ["OK"]
    signal clicked(int index)

    function u(n) { return Qt.resolvedUrl("assets/" + n + ".png") }

    onShownChanged: {
        if (shown) { exitAnim.stop(); enterAnim.restart() }
        else { enterAnim.stop(); exitAnim.restart() }
    }

    // block touches on whatever is behind the dialog
    MouseArea { anchors.fill: parent }
    Rectangle { anchors.fill: parent; color: "#aa000000"; opacity: box.opacity }

    Item {
        id: box
        width: 440
        height: btnRow.y + 72 + 23
        anchors.centerIn: parent

        SafePatch {
            anchors.fill: parent
            resource: "Dialog frame"
            source: root.u("popup_full_dark")
            border { left: 20; top: 16; right: 20; bottom: 24 }
        }

        SafeImage {
            x: 26; y: 20; width: 48; height: 48
            resource: root.error ? "Dialog alert icon" : "Dialog info icon"
            source: root.u(root.error ? "ic_dialog_alert" : "ic_dialog_info")
        }
        Text {
            x: 86; y: 20; width: box.width - 86 - 26; height: 48
            verticalAlignment: Text.AlignVCenter
            text: root.title; color: "white"; font.pixelSize: 30; font.bold: true; elide: Text.ElideRight
        }
        SafePatch {
            x: 26; y: 80; width: box.width - 52; height: 2
            resource: "Dialog title divider"
            source: root.u("dialog_divider_horizontal_light")
            border { left: 193; right: 194 }
        }
        Text {
            id: msg
            x: 26; y: 96; width: box.width - 52
            text: root.message; color: "white"; font.pixelSize: 24; wrapMode: Text.Wrap
        }

        Row {
            id: btnRow
            x: 26; y: msg.y + msg.paintedHeight + 24
            width: box.width - 52
            spacing: 8
            Repeater {
                model: root.buttons
                delegate: Item {
                    width: (btnRow.width - (root.buttons.length - 1) * 8) / root.buttons.length
                    height: 72
                    SafePatch {
                        anchors.fill: parent
                        resource: "Dialog button"
                        source: root.u(bma.pressed ? "btn_default_pressed" : "btn_default_normal")
                        border { left: 8; top: 8; right: 8; bottom: 14 }
                    }
                    Text { anchors.centerIn: parent; text: modelData; color: "black"; font.pixelSize: 26 }
                    MouseArea { id: bma; anchors.fill: parent; onClicked: root.clicked(index) }
                }
            }
        }
    }

    // Android 2.3.6 dialog_enter / dialog_exit
    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: box; property: "scale"; from: 0.9; to: 1.0; duration: 200; easing.type: Easing.OutQuad }
        NumberAnimation { target: box; property: "opacity"; from: 0.0; to: 1.0; duration: 200; easing.type: Easing.OutQuad }
    }
    ParallelAnimation {
        id: exitAnim
        NumberAnimation { target: box; property: "scale"; from: 1.0; to: 0.9; duration: 200; easing.type: Easing.InQuad }
        NumberAnimation { target: box; property: "opacity"; from: 1.0; to: 0.0; duration: 200; easing.type: Easing.InQuad }
    }
}
