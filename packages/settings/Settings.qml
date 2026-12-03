import QtQuick 2.12
import HelloOS.UI 1.0

// Settings in the Android 2.3.6 layout: dark list, 96 px rows (64 dp at hdpi), 33 px titles, 21 px summaries,
// an icon slot at the left of every row and the 2.3.6 list divider PNG. Put each row's icon in
// packages/settings/assets/<name>.png and set `icon: "<name>"` in the model; an empty icon draws nothing.
Rectangle {
    property bool lightScreen: false     // SystemUI themes its icons black/white from this
    id: root
    property string title: "Settings"
    property string kernel: ""
    property string page: "main"       // "main" | "about"
    readonly property string fwVersion: pkgs.info("systemui").version
    function handleBack() { if (page !== "main") { page = "main"; return true } return false }
    color: "#333333"

    Component.onCompleted: {
        kernel = hw.kernelVersion()
        if (kernel === "")
            pkgs.reportError("settings:kernel", "Kernel info unavailable", "Couldn’t read /proc/version, so the kernel version isn’t shown.")
    }

    TitleBar { id: tb; text: root.page === "about" ? "About phone" : "Settings" }
    ListView {
        visible: root.page === "main"
        anchors { top: tb.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: [
            { t: "Wireless & networks", s: "Wi‑Fi, Bluetooth, airplane mode", icon: "" },
            { t: "Sound",               s: "Ringtones, notifications, volume", icon: "" },
            { t: "Display",             s: "Brightness, screen timeout", icon: "" },
            { t: "Location & security", s: "My Location, screen lock", icon: "" },
            { t: "Applications",        s: "Manage applications", icon: "" },
            { t: "About phone",         s: "HelloOS 0.1" + (root.kernel !== "" ? " · " + root.kernel : ""), icon: "" }
        ]
        delegate: Item {
            width: ListView.view.width; height: 96
            Rectangle { anchors.fill: parent; color: "#fea50e"; visible: ima.pressed }
            SafeImage {
                x: 20; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72
                fillMode: Image.PreserveAspectFit; mandatory: false
                resource: modelData.t + " icon"
                source: modelData.icon !== "" ? pkgs.assetUrl("settings", "assets/" + modelData.icon + ".png") : ""
            }
            Text { x: 110; y: 14; width: parent.width - 126; text: modelData.t; color: ima.pressed ? "black" : "white"; font.pixelSize: 33; elide: Text.ElideRight }
            Text { x: 110; y: 56; width: parent.width - 126; text: modelData.s; color: ima.pressed ? "#222222" : "#bbbbbb"; font.pixelSize: 21; elide: Text.ElideRight }
            ListDivider { anchors.bottom: parent.bottom; width: parent.width }
            MouseArea { id: ima; anchors.fill: parent; onClicked: if (modelData.t === "About phone") root.page = "about" }
        }
    }

    // About phone: the firmware (this OS calls it "Firmware Version", not "Android version")
    ListView {
        visible: root.page === "about"
        anchors { top: tb.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: [
            { t: "Firmware Version",  s: root.fwVersion !== "" ? "HelloOS " + root.fwVersion : "Unknown" },
            { t: "Firmware codename", s: "PROJECTNECTAR" },
            { t: "Kernel version",    s: root.kernel !== "" ? root.kernel : "Unavailable" }
        ]
        delegate: Item {
            width: ListView.view.width; height: 96
            Text { x: 20; y: 12; width: parent.width - 40; text: modelData.t; color: "white"; font.pixelSize: 30; elide: Text.ElideRight }
            Text { x: 20; y: 52; width: parent.width - 40; text: modelData.s; color: "#bbbbbb"; font.pixelSize: 20
                   wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            ListDivider { anchors.bottom: parent.bottom; width: parent.width }
        }
    }
}
