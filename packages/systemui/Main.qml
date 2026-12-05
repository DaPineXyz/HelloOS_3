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
    property bool charging: false
    property bool booted: false
    property int wifi: -1              // -1 = no Wi-Fi connection
    property int cell: -1              // -1 = no modem / no reading
    property bool locked: false
    property bool recentsOpen: false
    property var recents: []           // package ids, newest first
    property var snaps: ({})           // appId -> grab result (kept so its image stays valid)
    property var call: null            // { number, incoming } while the in-call UI is up
    // Theme: black status/nav icons while an app with a white screen is showing, white otherwise.
    readonly property bool lightScreen: !locked && call === null && !recentsOpen && appShown
                                        && appLoader.item !== null && appLoader.item.lightScreen === true
    readonly property color uiColor: lightScreen ? "black" : "white"
    property var notifications: [
        { title: "Welcome to HelloOS", text: "Built from the Linux kernel, not Android", time: "now", icon: "stat_notify_chat" },
        { title: "USB debugging connected", text: "Select to disable USB debugging", time: "now", icon: "stat_notify_usb" }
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
    property bool pendingLoaded: true       // false while a launched app is waiting to be loaded by the open animation

    function setHome(shown) {
        var it = launcherLoader.item
        if (it) { it.homeScale = shown ? 1 : 0.85; it.homeOpacity = shown ? 1 : 0 }
    }
    function loadPending() { appLoader.opacity = 0; appLoader.setSource(pendingUrl, { title: pendingTitle }); pendingLoaded = true; appShown = true }
    function endOpen() {
        appFrame.visible = false
        if (currentApp !== "") {
            if (!pendingLoaded) { appLoader.setSource(pendingUrl, { title: pendingTitle }); pendingLoaded = true }
            appShown = true; appLoader.opacity = 1; appLoader.scale = 1; setHome(false)
        }
    }
    function endClose() {
        currentApp = ""; appShown = false; appLoader.source = ""
        appLoader.scale = 1; appLoader.opacity = 1; appFrame.visible = false; setHome(true)
    }
    function finishAnims() {
        if (openAnim.running) { openAnim.stop(); endOpen() }
        if (swapAnim.running) { swapAnim.stop(); endOpen() }
        if (closeAnim.running) { closeAnim.stop(); endClose() }
    }

    function launch(appId) {
        var p = pkgs.info(appId)
        if (!p.id) { raise("", "App not found", "The package \"" + appId + "\" is not installed."); return }
        var url = pkgs.entryUrl(appId)
        if (url === "") { raise("", "App can't start", p.name + " has no entry file (" + p.entry + ")."); return }
        if (appId === currentApp && appShown) { recentsOpen = false; return }
        recentsOpen = false
        touchRecent(appId)
        finishAnims()
        if (launcherLoader.item) launcherLoader.item.closeDrawer()
        if (currentApp !== "") {            // already inside an app: same opening animation (window zooms in over the old app),
            var leaving = currentApp        // started once the old app's snapshot is taken
            snapshot(function() {
                if (currentApp !== leaving) return          // something else happened meanwhile
                currentApp = appId; pendingUrl = url; pendingTitle = p.name; pendingLoaded = false
                appLoader.opacity = 0                       // the old app is hidden behind the new window
                appFrame.title = p.name; appFrame.scale = 0.8; appFrame.opacity = 0; appFrame.visible = true
                swapAnim.restart()
            })
            return
        }
        pendingLoaded = false
        currentApp = appId; pendingUrl = url; pendingTitle = p.name
        appFrame.title = p.name; appFrame.scale = 0.8; appFrame.opacity = 0; appFrame.visible = true
        openAnim.restart()
    }
    function closeApp() {
        if (currentApp === "") return
        snapshot()
        finishAnims()
        closeAnim.restart()
    }
    function goHome() {
        if (locked || call !== null) return
        recentsOpen = false
        if (launcherLoader.item) launcherLoader.item.closeDrawer()
        shade.close()
        closeApp()
    }
    function goBack() {
        if (locked || call !== null) return
        if (recentsOpen) recentsOpen = false
        else if (shade.openness > 0.5) shade.close()
        else if (launcherLoader.item && launcherLoader.item.drawerOpen) launcherLoader.item.closeDrawer()
        else if (currentApp !== "" && appShown && appLoader.item && typeof appLoader.item.handleBack === "function"
                 && appLoader.item.handleBack()) { /* the app handled it (e.g. left a sub-page) */ }
        else if (currentApp !== "") closeApp()
    }

    // ---------- recents / lock / calls ----------
    function snapshot(done) {             // picture of the running app for the recents card; done() runs once it is taken
        var id = currentApp
        if (id === "" || !appShown || !appLoader.item) { if (done) done(); return }
        var started = appLoader.grabToImage(function(r) {
            // the grab result object is destroyed after this callback, so keep the picture as a file
            var path = pkgs.snapshotPath(id)
            if (r.saveToFile(path)) {
                var s = {}
                for (var k in snaps) s[k] = snaps[k]
                s[id] = "file://" + path; snaps = s
            }
            if (done) done()
        })
        if (!started && done) done()      // can't grab: carry on without a picture
    }
    function touchRecent(id) {
        var l = [id]
        for (var i = 0; i < recents.length; ++i) if (recents[i] !== id) l.push(recents[i])
        recents = l.slice(0, 12)
    }
    function openRecents() {
        if (locked || call !== null) return
        shade.close()
        if (launcherLoader.item) launcherLoader.item.closeDrawer()
        snapshot()
        recentsOpen = true
    }
    function dismissTask(id) {
        recents = recents.filter(function(x) { return x !== id })
        var s = {}
        for (var k in snaps) if (k !== id) s[k] = snaps[k]
        snaps = s
        if (id === currentApp) { finishAnims(); endClose() }
    }
    function unlock() {
        if (!locked || unlockAnim.running) return
        uiSound.play("unlock")
        unlockAnim.start()
    }
    function lock(silent) {            // silent: no lock sound (the lock at the end of boot)
        if (!booted || locked) return
        recentsOpen = false; shade.close(); locked = true
        if (!silent) uiSound.play("lock")
    }
    function showCall(number, incoming) {
        if (pkgs.entryUrl("incallui") === "") { raise("pkg:incallui", "Call screen not found", "incallui.pkg is missing or has no entry file."); return }
        recentsOpen = false; shade.close()
        call = { number: number, incoming: incoming }
    }

    // ---------- DevTest ----------
    // The DevTest app can pin what the status bar shows. Keys: battery (0..100, -1 = no battery), charging (bool),
    // wifi (-1..4), cell (-1..4), data (bool: coloured "connected" Wi-Fi/signal art). A missing key = the real value.
    // The overrides live here (not in the app) so they survive closing DevTest; they reset on reboot.
    property var devOverride: ({})
    property int devNotes: 0
    function dv(key, real) { return devOverride[key] !== undefined ? devOverride[key] : real }
    readonly property int shownBattery: dv("battery", battery)
    readonly property bool shownCharging: dv("charging", charging)
    readonly property int shownWifi: dv("wifi", wifi)
    readonly property int shownCell: dv("cell", cell)
    readonly property bool shownData: dv("data", true)
    function devCommand(cmd, arg) {
        var o = {}
        for (var k in devOverride) o[k] = devOverride[k]
        if (cmd === "set") {
            if (arg.key === "charging" && arg.value && !dv("charging", charging)) uiSound.play("charge")   // like plugging in
            o[arg.key] = arg.value; devOverride = o
        } else if (cmd === "unset") { delete o[arg]; devOverride = o }
        else if (cmd === "reset") devOverride = ({})
        else if (cmd === "notify") {
            devNotes++
            notifications = notifications.concat([{ title: "DevTest notification " + devNotes, text: "Sent from the DevTest app",
                                                    time: "now", icon: "stat_notify_chat" }])
        }
        else if (cmd === "clearNotifications") notifications = []
        else if (cmd === "lock") lock(false)
        else if (cmd === "call") showCall("555-0123", true)
        else if (cmd === "error") raise("", "DevTest error dialog", "This test dialog was raised from the DevTest app.")
    }
    Connections {
        target: hw
        ignoreUnknownSignals: true
        onIncomingCall: win.showCall(number, true)
        onCallEnded: win.call = null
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
    SequentialAnimation {              // opening an app while another one is open: the same window animation, minus the home shrink
        id: swapAnim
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
        Keys.onPressed: if (event.key === Qt.Key_Sleep || event.key === Qt.Key_PowerOff
                            || (devMode && event.key === Qt.Key_L)) win.lock()

        UiSound { id: uiSound }            // framework/audio/ui/{lock,unlock,charge}.wav

        // behind the nav bar: white when the app's screen is white (the nav bar is 35% black on top)
        Rectangle { y: 752; width: 480; height: 48; color: win.lightScreen ? "white" : "black" }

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
            Binding {                     // DevTest: show it the current overrides (target only while DevTest is the running app)
                target: appLoader.item !== null && appLoader.item.devTest === true ? appLoader.item : null
                property: "dev"; value: win.devOverride
            }
            Connections {
                target: appLoader.item
                ignoreUnknownSignals: true
                onDevCommand: win.devCommand(cmd, arg)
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

        RecentsView {
            y: 38; width: 480; height: 714
            visible: win.recentsOpen
            tasks: win.recents.map(function(id) {
                var p = pkgs.info(id)
                return { id: id, name: p.name ? p.name : id, iconUrl: p.iconUrl ? p.iconUrl : "",
                         snap: win.snaps[id] ? win.snaps[id] : "" }
            })
            onChosen: win.launch(appId)
            onDismissed: win.dismissTask(appId)
        }

        NavBar {
            id: navBar
            y: 752
            visible: !win.locked && win.call === null
            tint: win.uiColor
            onBackClicked: win.goBack()
            onHomeClicked: win.goHome()
            onRecentsClicked: { if (win.recentsOpen) win.recentsOpen = false; else win.openRecents() }
        }

        NotificationShade {
            onControlError: win.raise("ctl:" + what, "Control panel", "Couldn't change " + what + ".\nIs rfkill installed?")
            id: shade
            notifications: win.notifications
            onClearAll: win.notifications = []
        }

        BootAnimation {
            // ends once the launcher is up (or has failed / is missing, so we never hang)
            ready: launcherLoader.status === Loader.Ready || launcherLoader.status === Loader.Error
                   || pkgs.entryUrl("launcher") === ""
            onFinished: { win.booted = true; win.lock(true) }
        }

        StatusBar {
            id: statusBar
            battery: win.shownBattery
            charging: win.shownCharging
            wifi: win.shownWifi
            cell: win.shownCell
            dataConnected: win.shownData
            notifications: win.notifications
            onPulled: if (!win.locked && win.call === null) shade.openness = Math.max(0, Math.min(1, y / 700))
            onReleased: shade.settle()
        }

        // lock screen (LockScreen.qml, part of SystemUI); the in-call UI is its own package (incallui.pkg)
        LockScreen {
            id: lockScreen
            z: 90
            visible: win.locked
            onUnlock: win.unlock()
        }
        SequentialAnimation {              // unlock: the lock screen slides up and fades, revealing the home screen
            id: unlockAnim
            ParallelAnimation {
                NumberAnimation { target: lockScreen; property: "y"; from: 0; to: -220; duration: 260; easing.type: Easing.InQuad }
                NumberAnimation { target: lockScreen; property: "opacity"; from: 1; to: 0; duration: 260; easing.type: Easing.InQuad }
            }
            ScriptAction { script: { win.locked = false; lockScreen.y = 0; lockScreen.opacity = 1 } }
        }
        Loader {
            id: callLoader
            z: 95; width: 480; height: 800
            active: win.call !== null
            source: pkgs.entryUrl("incallui")
            onStatusChanged: if (status === Loader.Error) {
                win.call = null
                win.raise("pkg:incallui:load", "Call screen crashed", "incallui.pkg failed to load. See /var/log/helloos.log.")
            }
        }
        Binding { target: callLoader.item; property: "number"; value: win.call ? win.call.number : ""; when: callLoader.item !== null }
        Binding { target: callLoader.item; property: "incoming"; value: win.call ? win.call.incoming : false; when: callLoader.item !== null }
        Connections {
            target: callLoader.item
            ignoreUnknownSignals: true
            onAnswered: win.call = { number: win.call.number, incoming: false }
            onHungUp: win.call = null
        }

        Dialog {
            id: errDialog
            error: true
            onClicked: { shown = false; win.showNextError() }
        }
    }

    // Battery from sysfs. No battery -> the status bar shows the plugged-in icon (no mock value).
    property bool chargeKnown: false
    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            var c = hw.batteryCharging()
            if (win.chargeKnown && c && !win.charging) uiSound.play("charge")   // plugged in (not at startup)
            win.chargeKnown = true
            win.battery = hw.batteryPercent(); win.charging = c
            win.wifi = hw.wifiLevel(); win.cell = hw.signalLevel()
        }
    }
}
