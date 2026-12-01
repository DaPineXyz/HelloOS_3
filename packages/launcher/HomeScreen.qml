import QtQuick 2.12

Item {
    id: root
    signal launch(string appId)
    signal openDrawer()
    property real contentScale: 1       // animated by SystemUI when apps open/close
    property real contentOpacity: 1

    // wallpaper
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#16363a" }
            GradientStop { position: 0.55; color: "#0b1f22" }
            GradientStop { position: 1.0; color: "#05100f" }
        }
    }

    // everything except the wallpaper (this is what shrinks/fades)
    Item {
        id: homeContent
        anchors.fill: parent
        scale: root.contentScale; opacity: root.contentOpacity

    // clock widget
    Column {
        anchors { top: parent.top; topMargin: 70; horizontalCenter: parent.horizontalCenter }
        spacing: 2
        Text { id: t; anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.pixelSize: 84; font.weight: Font.Light }
        Text { id: d; anchors.horizontalCenter: parent.horizontalCenter; color: "#bbb"; font.pixelSize: 18 }
        Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { var n = new Date(); t.text = Qt.formatTime(n, "h:mm"); d.text = Qt.formatDate(n, "dddd, MMMM d") } }
    }

    // page dots
    Row {
        anchors { bottom: dock.top; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
        spacing: 8
        Repeater { model: 5; delegate: Rectangle { width: 8; height: 8; radius: 4; color: index === 2 ? "white" : "#66ffffff" } }
    }

    // dock: package ids; "@drawer" is the app-drawer button
    Rectangle {
        id: dock
        anchors.bottom: parent.bottom; width: parent.width; height: 84
        gradient: Gradient { GradientStop { position: 0; color: "#22000000" } GradientStop { position: 1; color: "#aa000000" } }
        Row {
            anchors.centerIn: parent
            spacing: 24
            Repeater {
                model: ["phone", "contacts", "@drawer", "browser"]
                delegate: AppIcon {
                    property bool isDrawer: modelData === "@drawer"
                    property var pkg: isDrawer ? ({}) : pkgs.info(modelData)
                    showLabel: false
                    visible: isDrawer || !!pkg.id          // missing app: slot stays empty
                    iconName: isDrawer ? "App drawer" : (pkg.name ? pkg.name : modelData)
                    iconUrl: isDrawer ? Qt.resolvedUrl("assets/drawer.png") : (pkg.iconUrl ? pkg.iconUrl : "")
                    onClicked: isDrawer ? root.openDrawer() : root.launch(modelData)
                    Component.onCompleted: if (!isDrawer && !pkg.id)
                        pkgs.reportError("dock:" + modelData, "App not found",
                                         "The dock wants \"" + modelData + "\" but that package is not installed.")
                }
            }
        }
    }
    }
}
