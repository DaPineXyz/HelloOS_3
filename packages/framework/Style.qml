pragma Singleton
import QtQuick 2.12

// Shared colours and sizes. Use these instead of hard-coding values in apps and SystemUI:
//   import HelloOS.UI 1.0   ...   color: Style.accent
QtObject {
    readonly property color accent: "#fea50e"                  // highlight / pressed / "on"
    readonly property color statusBar: "black"                 // status bar: fully black
    readonly property color navBar: "#59000000"                // nav bar: black at 35%
    readonly property color textPrimary: "white"
    readonly property color textSecondary: "#bbbbbb"
    readonly property color listBackground: "#333333"          // dark Settings-style lists
    readonly property color lightBackground: "#f2f2f2"         // light app screens
    readonly property color tileOff: "#4a4a4a"
    readonly property int rowHeight: 96                        // Android 2.3.6 list row at hdpi
    readonly property int titleSize: 33
    readonly property int summarySize: 21
}
