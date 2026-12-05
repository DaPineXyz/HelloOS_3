import QtQuick 2.12
import HelloOS.UI 1.0

// About phone: the firmware (this OS calls it "Firmware Version", not "Android version").
ListView {
    id: root
    property string kernel: ""
    property string fwVersion: ""
    clip: true
    model: [
        { t: "Firmware Version",  s: root.fwVersion !== "" ? "HelloOS " + root.fwVersion : "Unknown" },
        { t: "Firmware codename", s: "PROJECTNECTAR" },
        { t: "Kernel version",    s: root.kernel !== "" ? root.kernel : "Unavailable" }
    ]
    delegate: Item {
        width: ListView.view.width; height: Style.rowHeight
        Text { x: 20; y: 12; width: parent.width - 40; text: modelData.t; color: Style.textPrimary; font.pixelSize: 30; elide: Text.ElideRight }
        Text { x: 20; y: 52; width: parent.width - 40; text: modelData.s; color: Style.textSecondary; font.pixelSize: 20
               wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        ListDivider { anchors.bottom: parent.bottom; width: parent.width }
    }
}
