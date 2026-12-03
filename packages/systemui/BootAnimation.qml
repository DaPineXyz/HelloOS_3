import QtQuick 2.12
import HelloOS.UI 1.0

// HelloOS boot animation player.
//
// The C++ side (`bootanim.load()`) unzips boot_anim.zip:
//   parts play in order; each part plays `count` times (0 = loop until the system is ready),
//   waits `pause` frames, and may carry an <s file=.../> command = a sound played ONE time
//   when that part starts (an <s> outside any part plays once at the very start).
// No boot_anim.zip -> logo_fallback.png from systemui.pkg is drawn instead.
//
// SystemUI sets `ready` once the launcher has loaded; the animation then ends (finite parts
// still play to completion first) and fades out. `finished()` fires after the fade.
Rectangle {
    id: root
    anchors.fill: parent
    color: "black"
    z: 1000
    property bool ready: false
    signal finished()

    property var cfg: ({ ok: false })
    property int p: 0               // current part
    property int f: 0               // current frame in that part
    property int loops: 0           // finished runs of the current part
    property int pauseLeft: 0
    property bool advancing: false  // waiting out a part's `pause`, then move to the next part
    property bool allPlayed: false
    property bool ending: false

    function frameUrl(pi, fi) { return cfg.parts[pi].frames[fi] }

    // ----- sound: the `s` command (plays once; WAV via QtMultimedia, loaded on demand) -----
    function playSound(url) {
        if (url === "") return
        try {
            console.log("boot animation: sound " + url)
            var s = Qt.createQmlObject('import QtMultimedia 5.12; SoundEffect { loops: 1 }', root, "bootsound")
            s.source = url
            s.play()
        } catch (e) {
            console.warn("boot animation: can't play sound (" + e + ")")   // no audio stack = not fatal
        }
    }

    // ----- start -----
    Component.onCompleted: {
        cfg = bootanim.load()
        console.log("boot animation: " + (cfg.ok ? cfg.source + " (" + cfg.parts.length + " parts, " + cfg.fps + " fps)"
                                                   : "no boot_anim.zip, using logo_fallback.png"))
        if (cfg.ok) {
            color = cfg.background
            playSound(cfg.sound)
            startPart()
            player.interval = Math.round(1000 / cfg.fps)
            player.start()
        } else {
            playSound("")
            minShow.start()                    // fallback logo: show at least 2 s
        }
        hardCap.start()
    }

    function startPart() {
        f = 0; loops = 0
        shown.source = frameUrl(p, 0)
        playSound(cfg.parts[p].sound)          // once per part, not per loop
        prefetch.source = peekNext()
    }
    function peekNext() {                      // the frame after the current one (prefetch)
        var part = cfg.parts[p]
        if (f + 1 < part.frames.length) return part.frames[f + 1]
        if (part.count === 0 || loops + 1 < part.count) return part.frames[0]
        return p + 1 < cfg.parts.length ? cfg.parts[p + 1].frames[0] : ""
    }
    function tick() {
        if (pauseLeft > 0) { pauseLeft--; return }
        if (advancing) {
            advancing = false; p++; startPart(); return
        }
        var part = cfg.parts[p]
        if (f + 1 < part.frames.length) { f++; shown.source = part.frames[f]; prefetch.source = peekNext(); return }
        loops++                                // one run of this part is complete
        var again = part.count === 0 ? !ready : loops < part.count
        if (again) { f = 0; shown.source = part.frames[0]; prefetch.source = peekNext(); return }
        if (p + 1 >= cfg.parts.length) { player.stop(); allPlayed = true; checkEnd(); return }
        pauseLeft = part.pause
        advancing = true
    }

    // ----- end: everything played AND the system is ready -> fade out -----
    function checkEnd() {
        if (!allPlayed || !ready || ending) return
        ending = true
        fadeOut.start()
    }
    onReadyChanged: checkEnd()
    Timer { id: player; repeat: true; onTriggered: root.tick() }
    Timer { id: minShow; interval: 2000; onTriggered: { root.allPlayed = true; root.checkEnd() } }
    Timer {                                    // never hang on a black screen if the UI never gets ready
        id: hardCap; interval: 30000
        onTriggered: { root.allPlayed = true; root.ready = true; player.stop(); root.checkEnd() }
    }
    SequentialAnimation {
        id: fadeOut
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 300 }
        ScriptAction { script: { console.log("boot animation: finished"); root.visible = false; root.finished() } }
    }

    // ----- drawing -----
    Image {                                    // the current animation frame
        id: shown
        anchors.fill: parent
        visible: root.cfg.ok
        fillMode: Image.PreserveAspectFit
        smooth: true
        cache: true                            // hits the pixmap cache filled by `prefetch`
    }
    Image {                                    // decodes the next frame in the background
        id: prefetch
        visible: false
        asynchronous: true
        cache: true
        width: 1; height: 1
    }
    SafeImage {                                // fallback: logo_fallback.png from systemui.pkg
        anchors.centerIn: parent
        visible: !root.cfg.ok
        resource: "Boot logo (logo_fallback.png)"
        source: root.cfg.ok ? "" : pkgs.assetUrl("systemui", "assets/logo_fallback.png")
        mandatory: !root.cfg.ok
        smooth: true
    }
}
