import QtQuick 2.12
import HelloOS.UI 1.0

// Navigation bar: Back / Home / Recents (SVGs from systemui.pkg), black at 35%. Icons are tinted to `tint`.
Item {
    id: root
    width: 480; height: 48
    property color tint: "white"
    signal backClicked()
    signal homeClicked()
    signal recentsClicked()

    Rectangle { anchors.fill: parent; color: Style.navBar }
    Row {
        anchors.fill: parent
        Repeater {
            model: [ { n: "ic_navbar_back", r: "Back key icon" }, { n: "ic_navbar_home", r: "Home key icon" }, { n: "ic_navbar_recents", r: "Recents key icon" } ]
            delegate: Item {
                width: 160; height: 48
                ThemedImage {
                    anchors.centerIn: parent; width: 32; height: 32; sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectFit; smooth: true
                    tint: root.tint
                    resource: modelData.r
                    file: pkgs.assetUrl("systemui", "assets/" + modelData.n + ".svg")
                    opacity: ma.pressed ? 1.0 : 0.85
                    scale: ma.pressed ? 0.92 : 1
                }
                MouseArea {
                    id: ma; anchors.fill: parent
                    onClicked: { if (index === 0) root.backClicked(); else if (index === 1) root.homeClicked(); else root.recentsClicked() }
                }
            }
        }
    }
}
