import QtQuick 2.12

// The home screen + app drawer. SystemUI sets `apps` (from the installed packages)
// and listens for launch(appId).
Item {
    id: root
    property var apps: []
    property bool drawerOpen: false
    property real homeScale: 1          // SystemUI animates these while apps open/close
    property real homeOpacity: 1
    signal launch(string appId)
    function closeDrawer() { drawerOpen = false }

    HomeScreen {
        anchors.fill: parent
        contentScale: root.homeScale; contentOpacity: root.homeOpacity
        onLaunch: root.launch(appId)
        onOpenDrawer: root.drawerOpen = true
    }
    AppDrawer {
        apps: root.apps
        open: root.drawerOpen
        onLaunch: root.launch(appId)
    }
}
