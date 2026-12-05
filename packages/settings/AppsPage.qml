import QtQuick 2.12
import HelloOS.UI 1.0

// All apps: every installed app package, with its icon (or the framework's default icon).
ListView {
    clip: true
    model: pkgs.apps
    delegate: Item {
        width: ListView.view.width; height: Style.rowHeight
        AppIconImage { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 64; height: 64; source: modelData.iconUrl ? modelData.iconUrl : "" }
        Text { x: 100; y: 14; width: parent.width - 116; text: modelData.name; color: Style.textPrimary; font.pixelSize: 30; elide: Text.ElideRight }
        Text { x: 100; y: 56; width: parent.width - 116; text: "Version " + modelData.version + " \u00b7 " + modelData.id; color: Style.textSecondary; font.pixelSize: 20; elide: Text.ElideRight }
        ListDivider { anchors.bottom: parent.bottom; width: parent.width }
    }
}
