import QtQuick 2.12
import HelloOS.UI 1.0

// In-call screen. Incoming: Answer / Decline. Active: call timer, Mute, Speaker, End call.
// Buttons are text on this package's own PNGs (assets/btn_*.png); the contact picture is assets/ic_contact_picture.png.
// SystemUI sets `number` / `incoming` and listens for answered() / hungUp().
Item {
    id: root
    width: 480; height: 800
    property string number: ""
    property bool incoming: true
    property bool lightScreen: false
    property bool muted: false
    property bool speaker: false
    property int seconds: 0
    signal answered()
    signal hungUp()

    onIncomingChanged: seconds = 0
    Timer { interval: 1000; running: !root.incoming; repeat: true; onTriggered: root.seconds++ }

    Rectangle { anchors.fill: parent; color: "#0d1117" }

    Column {
        y: 90; width: parent.width; spacing: 14
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: "#bbbbbb"; font.pixelSize: 22
               text: root.incoming ? "Incoming call" : Qt.formatTime(new Date(0, 0, 0, 0, Math.floor(root.seconds / 60), root.seconds % 60), "mm:ss") }
        SafeImage {
            anchors.horizontalCenter: parent.horizontalCenter; width: 160; height: 160; smooth: true
            resource: "Contact picture (incallui/assets/ic_contact_picture.png)"
            source: Qt.resolvedUrl("assets/ic_contact_picture.png")
        }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: "white"; font.pixelSize: 40
               text: root.number !== "" ? root.number : "Unknown number"; elide: Text.ElideMiddle }
    }

    // incoming: Answer / Decline
    Row {
        visible: root.incoming
        x: 30; y: 680; spacing: 20
        CallButton { width: 200; text: "Answer";  skin: "green"; onClicked: root.answered() }
        CallButton { width: 200; text: "Decline"; skin: "red";   onClicked: root.hungUp() }
    }
    // active: Mute / Speaker, End call
    Column {
        visible: !root.incoming
        x: 30; y: 580; spacing: 20
        Row {
            spacing: 20
            CallButton { width: 200; text: "Mute";    skin: root.muted ? "grey_on" : "grey";   onClicked: root.muted = !root.muted }
            CallButton { width: 200; text: "Speaker"; skin: root.speaker ? "grey_on" : "grey"; onClicked: root.speaker = !root.speaker }
        }
        CallButton { width: 420; text: "End call"; skin: "red"; onClicked: root.hungUp() }
    }
}
