import QtQuick 2.12
import HelloOS.UI 1.0

// One layer of BatteryIcon: identical 22x38 geometry for every SVG so all layers line up.
ThemedImage {
    width: 22; height: 38
    sourceSize: Qt.size(88, 152)    // rendered 4x so it stays sharp when the screen is scaled
    fillMode: Image.Stretch
    smooth: true
}
