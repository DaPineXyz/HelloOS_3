import QtQuick 2.12
import HelloOS.UI 1.0

// DevTest: developer tools. Pins what the status bar shows (battery level / charging / no battery, Wi-Fi, signal)
// and fires test events (notification, lock, incoming call, error dialog).
// The overrides live in SystemUI (Main.qml: devOverride), not here, so they survive closing this app.
// SystemUI finds this app through `devTest`, feeds it `dev` and listens for devCommand().
Rectangle {
    id: root
    readonly property bool devTest: true
    property bool lightScreen: false     // SystemUI themes its icons black/white from this
    property string title: "DevTest"
    property var dev: ({})               // current overrides (set by SystemUI); a missing key = real hardware value
    signal devCommand(string cmd, var arg)
    color: "#333333"

    function has(k) { return dev[k] !== undefined }
    function set(k, v) { devCommand("set", { key: k, value: v }) }
    function unset(k) { devCommand("unset", k) }

    // ----- battery -----
    property int hwLevel: 50
    readonly property bool pinned: has("battery") && dev.battery >= 0     // a battery level is being forced
    readonly property bool noBattery: has("battery") && dev.battery < 0
    readonly property int level: pinned ? dev.battery : hwLevel
    function setLevel(v) { set("battery", Math.max(0, Math.min(100, Math.round(v)))) }
    function ensureBattery() { if (!pinned) setLevel(level) }             // charging/unplugged only make sense with a battery
    Component.onCompleted: { var b = hw.batteryPercent(); hwLevel = b >= 0 ? b : 50 }

    function wifiText() { return !has("wifi") ? "automatic (hardware)" : dev.wifi < 0 ? "off (icon hidden)" : "level " + dev.wifi }
    function cellText() { return !has("cell") ? "automatic (hardware)" : dev.cell < 0 ? "none (no modem icon)" : "level " + dev.cell }
    function powerText() {
        if (noBattery) return "no battery (plugged-in icon)"
        if (!pinned && !has("charging")) return "automatic (hardware)"
        return level + "%, " + (has("charging") ? (dev.charging ? "charging" : "not charging") : "charging: hardware")
    }

    TitleBar { id: tb; text: root.title }
    Flickable {
        anchors { top: tb.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentWidth: width; contentHeight: col.height + 24
        clip: true; flickableDirection: Flickable.VerticalFlick

        Column {
            id: col
            x: 12; y: 8; width: 456; spacing: 8

            // ---- Battery ----
            Text { text: "Battery"; color: "#fea50e"; font.pixelSize: 26; font.bold: true }
            Text { width: parent.width; text: root.powerText(); color: "#bbbbbb"; font.pixelSize: 20; wrapMode: Text.Wrap }
            DevRow {
                width: parent.width
                labels: ["Auto", "Unplugged", "Charging", "No battery"]
                current: root.noBattery ? 3 : (!root.pinned && !root.has("charging")) ? 0
                         : root.has("charging") ? (root.dev.charging ? 2 : 1) : -1
                onPicked: {
                    if (index === 0) { root.unset("battery"); root.unset("charging") }
                    else if (index === 1) { root.ensureBattery(); root.set("charging", false) }
                    else if (index === 2) { root.ensureBattery(); root.set("charging", true) }
                    else root.set("battery", -1)
                }
            }
            Text { text: "Level: " + root.level + "%" + (root.pinned ? "" : "  (hardware)"); color: "white"; font.pixelSize: 28 }
            DevRow {
                width: parent.width
                labels: ["−10", "−1", "+1", "+10"]
                onPicked: root.setLevel(root.level + [-10, -1, 1, 10][index])
            }
            DevRow {
                width: parent.width
                labels: ["0%", "5%", "15%", "50%", "100%"]
                onPicked: root.setLevel([0, 5, 15, 50, 100][index])
            }

            // ---- Wi-Fi ----
            Item { width: 1; height: 8 }
            Text { text: "Wi-Fi"; color: "#fea50e"; font.pixelSize: 26; font.bold: true }
            Text { text: root.wifiText(); color: "#bbbbbb"; font.pixelSize: 20 }
            DevRow {
                width: parent.width
                labels: ["Auto", "Off", "0", "1", "2", "3", "4"]
                current: !root.has("wifi") ? 0 : root.dev.wifi < 0 ? 1 : 2 + root.dev.wifi
                onPicked: { if (index === 0) root.unset("wifi"); else root.set("wifi", index === 1 ? -1 : index - 2) }
            }

            // ---- Signal ----
            Item { width: 1; height: 8 }
            Text { text: "Cell signal"; color: "#fea50e"; font.pixelSize: 26; font.bold: true }
            Text { text: root.cellText(); color: "#bbbbbb"; font.pixelSize: 20 }
            DevRow {
                width: parent.width
                labels: ["Auto", "None", "0", "1", "2", "3", "4"]
                current: !root.has("cell") ? 0 : root.dev.cell < 0 ? 1 : 2 + root.dev.cell
                onPicked: { if (index === 0) root.unset("cell"); else root.set("cell", index === 1 ? -1 : index - 2) }
            }

            // ---- Network art ----
            Item { width: 1; height: 8 }
            Text { text: "Wi-Fi / signal icon style"; color: "#fea50e"; font.pixelSize: 26; font.bold: true }
            DevRow {
                width: parent.width
                labels: ["Auto", "Connected", "Not connected"]
                current: !root.has("data") ? 0 : root.dev.data ? 1 : 2
                onPicked: { if (index === 0) root.unset("data"); else root.set("data", index === 1) }
            }

            // ---- Test events ----
            Item { width: 1; height: 8 }
            Text { text: "Test events"; color: "#fea50e"; font.pixelSize: 26; font.bold: true }
            DevRow {
                width: parent.width
                labels: ["Add notification", "Clear notifications"]
                onPicked: root.devCommand(index === 0 ? "notify" : "clearNotifications", null)
            }
            DevRow {
                width: parent.width
                labels: ["Lock screen", "Incoming call", "Error dialog"]
                onPicked: root.devCommand(["lock", "call", "error"][index], null)
            }

            Item { width: 1; height: 8 }
            DevButton { width: parent.width; text: "Reset all overrides"; onClicked: root.devCommand("reset", null) }
        }
    }
}
