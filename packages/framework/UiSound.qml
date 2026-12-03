import QtQuick 2.12

// System UI sounds, played from framework/audio/ui/<name>.wav (lock, unlock, charge).
//   UiSound { id: sounds }   ...   sounds.play("unlock")
// A missing sound file raises the usual "Missing resource" dialog (once per sound). No audio device
// is not an error: the sound is just skipped (logged). WAV only (QtMultimedia SoundEffect).
Item {
    id: root
    property var cache: ({})

    function play(name) {
        var url = Qt.resolvedUrl("audio/ui/" + name + ".wav")
        if (!pkgs.fileExists(String(url))) {
            pkgs.reportError("res:sound:" + name, "Missing resource",
                             "UI sound \"" + name + "\" could not be loaded:\n" + url + "\n(file not found)")
            return
        }
        var s = cache[name]
        if (!s) {
            try {
                s = Qt.createQmlObject('import QtMultimedia 5.12; SoundEffect { loops: 1 }', root, "uisound")
                s.source = url
                cache[name] = s
            } catch (e) {
                console.warn("ui sound: can't play " + name + " (" + e + ")")
                return
            }
        }
        s.play()
    }
}
