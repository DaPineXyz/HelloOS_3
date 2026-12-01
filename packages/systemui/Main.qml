import QtQuick 2.12
import QtQuick.Window 2.12
import HelloOS.UI 1.0

// HelloOS System UI: window, status bar, notification shade, soft keys, window animations, boot
// animation and the error-dialog queue. The launcher and every app are separate
// packages that this file loads.
Window {
    id: win
    visible: true
    color: "black"
    title: "HelloOS"
    width: 480; height: 800
    visibility: devMode ? Window.Windowed : Window.FullScreen

    property string currentApp: ""     // package id of the running app; "" = launcher
    property int battery: -1           // -1 = no battery: plugged-in icon is shown
    property bool booted: false
    property var notifications: [
        { title: "Welcome to HelloOS", text: "Built from the Linux kernel, not Android", time: "now", icon: "stat_notify_chat" },
        { title: "USB debugging connected", text: "Select to disable USB debugging", time: "now", icon: "stat_notify_sdcard_usb" }
    ]

    // ---------- error dialogs ----------
    // Anyone can call pkgs.reportError(key, title, message). Same non-empty key = shown once per boot.
    // Dialogs wait until the boot animation is done, then appear one after another.
    property var errQueue: []
    property var errSeen: ({})
    function raise(key, title, message) {
        if (key !== "") {
            if (errSeen[key]) return
            errSeen[key] = true
        }
        errQueue.push({ title: title, message: message })
        showNextError()
    }
    function showNextError() {
        if (!booted || errDialog.shown || errQueue.length === 0) return
        var e = errQueue.shift()
        errDialog.title = e.title
        errDialog.message = e.message
        errDialog.shown = true
    }
    onBootedChanged: showNextError()

    Connections {
        target: pkgs
        onErrorRaised: win.raise(key, title, message)
    }
    Component.onCompleted: {
        var pend = pkgs.takePendingErrors()
        for (var i = 0; i < pend.length; ++i) raise(pend[i].key, pend[i].title, pend[i].message)
        if (pkgs.entryUrl("launcher") === "")
            raise("pkg:launcher", "Launcher not found", "launcher.pkg is missing or has no entry file.\nThere is no home screen.")
    }

    // ---------- navigation ----------
    // Window animation:
    //  open : the home screen's content shrinks + fades out (150 ms); an empty window frame appears in the middle
    //         and grows to full size while fading in (250 ms); then the app is loaded and fades in (120 ms).
    //  close: (fast) the app shrinks + fades out (100 ms), then the home screen grows back and fades in (120 ms).
    property bool appShown: false
    property string pendingUrl: ""
    property string pendingTitle: ""

    function setHome(shown) {
        var it = launcherLoader.item
        if (it) { it.homeScale = shown ? 1 : 0.85; it.homeOpacity = shown ? 1 : 0 }
    }
    function loadPending() { appLoader.opacity = 0; appLoader.setSource(pendingUrl, { title: pendingTitle }); appShown = true }
    function endOpen() {
        appFrame.visible = false
        if (currentApp !== "") {
            if (String(appLoader.source) === "") appLoader.setSource(pendingUrl, { title: pendingTitle })
            appShown = true; appLoader.opacity = 1; appLoader.scale = 1; setHome(false)
        }
    }
    function endClose() {
        currentApp = ""; appShown = false; appLoader.source = ""
        appLoader.scale = 1; appLoader.opacity = 1; appFrame.visible = false; setHome(true)
    }
    function finishAnims() {
        if (openAnim.running) { openAnim.stop(); endOpen() }
        if (closeAnim.running) { closeAnim.stop(); endClose() }
    }

    function launch(appId) {
        var p = pkgs.info(appId)
        if (!p.id) { raise("", "App not found", "The package \"" + appId + "\" is not installed."); return }
        var url = pkgs.entryUrl(appId)
        if (url === "") { raise("", "App can't start", p.name + " has no entry file (" + p.entry + ")."); return }
        finishAnims()
        if (launcherLoader.item) launcherLoader.item.closeDrawer()
        if (currentApp !== "") {            // already inside an app: swap without a transition
            currentApp = appId
            appLoader.setSource(url, { title: p.name })
            return
        }
        currentApp = appId; pendingUrl = url; pendingTitle = p.name
        appFrame.title = p.name; appFrame.scale = 0.8; appFrame.opacity = 0; appFrame.visible = true
        openAnim.restart()
    }
    function closeApp() {
        if (currentApp === "") return
        finishAnims()
        closeAnim.restart()
    }
    function goHome() {
        if (launcherLoader.item) launcherLoader.item.closeDrawer()
        shade.close()
        closeApp()
    }
    function goBack() {
        if (shade.openness > 0.5) shade.close()
        else if (launcherLoader.item && launcherLoader.item.drawerOpen) launcherLoader.item.closeDrawer()
        else if (currentApp !== "") closeApp()
    }

    SequentialAnimation {
        id: openAnim
        ParallelAnimation {
            NumberAnimation { target: launcherLoader.item; property: "homeScale"; from: 1; to: 0.85; duration: 150; easing.type: Easing.InQuad }
            NumberAnimation { target: launcherLoader.item; property: "homeOpacity"; from: 1; to: 0; duration: 150; easing.type: Easing.InQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: appFrame; property: "scale"; from: 0.8; to: 1; duration: 250; easing.type: Easing.OutQuad }
            NumberAnimation { target: appFrame; property: "opacity"; from: 0; to: 1; duration: 250; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: win.loadPending() }
        ParallelAnimation {
            NumberAnimation { target: appLoader; property: "opacity"; from: 0; to: 1; duration: 120 }
            NumberAnimation { target: appFrame; property: "opacity"; to: 0; duration: 120 }
        }
        ScriptAction { script: appFrame.visible = false }
    }
    SequentialAnimation {
        id: closeAnim
        ParallelAnimation {
            NumberAnimation { target: appLoader; property: "scale"; from: 1; to: 0.8; duration: 100; easing.type: Easing.InQuad }
            NumberAnimation { target: appLoader; property: "opacity"; from: 1; to: 0; duration: 100; easing.type: Easing.InQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: launcherLoader.item; property: "homeScale"; from: 0.85; to: 1; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: launcherLoader.item; property: "homeOpacity"; from: 0; to: 1; duration: 120; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: win.endClose() }
    }

    Item {
        id: screen
        width: 480; height: 800
        anchors.centerIn: parent
        scale: Math.min(win.width / 480, win.height / 800)
        clip: true
        focus: true
        Keys.onEscapePressed: win.goBack()

        // ---- content area (between status bar and soft keys) ----
        Item {
            id: content
            y: 38; width: 480; height: 714

            Loader {                      // launcher.pkg
                id: launcherLoader
                anchors.fill: parent
                source: pkgs.entryUrl("launcher")
                onLoaded: item.apps = pkgs.apps
                onStatusChanged: if (status === Loader.Error)
                    win.raise("pkg:launcher:load", "Launcher crashed", "launcher.pkg failed to load. See /var/log/helloos.log.")
            }
            Connections {
                target: launcherLoader.item
                ignoreUnknownSignals: true
                onLaunch: win.launch(appId)
            }
            Loader {                      // the running app's package
                id: appLoader
                anchors.fill: parent
                visible: win.appShown
                onStatusChanged: if (status === Loader.Error) {
                    var n = win.currentApp
                    win.currentApp = ""
                    win.finishAnims()
                    win.appShown = false; source = ""; scale = 1; opacity = 1; win.setHome(true)
                    win.raise("", "App crashed", "\"" + n + "\" failed to load. See /var/log/helloos.log.")
                }
            }
            // empty window frame shown while an app opens (the app itself loads once the frame has grown)
            Item {
                id: appFrame
                property string title: ""
                width: parent.width; height: parent.height
                visible: false; opacity: 0; scale: 0.8
                Rectangle { anchors.fill: parent; color: "#222222" }
                TitleBar { text: appFrame.title }
            }
        }

        // ---- soft-key bar: Back / Home / Menu (Android 2.3.6 PNGs: keyboard_background + ic_menu_*) ----
        Item {
            y: 752; width: 480; height: 48
            SafePatch {
                anchors.fill: parent
                resource: "Soft-key bar background"
                source: pkgs.assetUrl("systemui", "assets/navbar_background.png")
                border { top: 3 }
            }
            Row {
                anchors.fill: parent
                Repeater {
                    model: [ { n: "ic_menu_back", r: "Back key icon" }, { n: "ic_menu_home", r: "Home key icon" }, { n: "ic_menu_more", r: "Menu key icon" } ]
                    delegate: Item {
                        width: 160; height: 48
                        SafeImage {
                            anchors.centerIn: parent; width: 40; height: 40
                            fillMode: Image.PreserveAspectFit; smooth: true
                            resource: modelData.r
                            source: pkgs.assetUrl("systemui", "assets/" + modelData.n + ".png")
                            opacity: ma.pressed ? 1.0 : 0.75
                            scale: ma.pressed ? 0.92 : 1
                        }
                        MouseArea {
                            id: ma; anchors.fill: parent
                            onClicked: { if (index === 0) win.goBack(); else if (index === 1) win.goHome() }
                        }
                    }
                }
            }
        }

        NotificationShade {
            id: shade
            notifications: win.notifications
            onClearAll: win.notifications = []
        }

        BootAnimation { onFinished: win.booted = true }

        StatusBar {
            id: statusBar
            battery: win.battery
            notifications: win.notifications
            onPulled: shade.openness = Math.max(0, Math.min(1, y / 700))
            onReleased: shade.settle()
        }

        Dialog {
            id: errDialog
            error: true
            onClicked: { shown = false; win.showNextError() }
        }
    }

    // Battery from sysfs. No battery -> the status bar shows the plugged-in icon (no mock value).
    Timer {
        interval: 30000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: win.battery = hw.batteryPercent()
    }
}
