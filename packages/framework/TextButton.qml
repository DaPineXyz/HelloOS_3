import QtQuick 2.12

// A plain text button (light style): label on a rounded rectangle, accent colour while pressed, dimmed when disabled.
Rectangle {
    id: root
    property string text: ""
    signal clicked()
    width: 80; height: 40; radius: 5
    color: ma.pressed && enabled ? Style.accent : "#f4f4f4"
    border.color: "#999999"
    opacity: enabled ? 1 : 0.45
    Text { anchors.centerIn: parent; text: root.text; font.pixelSize: 17; color: "#222222" }
    MouseArea { id: ma; anchors.fill: parent; enabled: root.enabled; onClicked: root.clicked() }
}
