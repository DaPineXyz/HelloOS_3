import QtQuick 2.12

// A SafeImage that is repainted in one colour (via the shell's image://tint provider), keeping its alpha.
// Give it `file` (PNG or SVG) and `tint`; used for the status bar, nav bar and battery so they can be
// white on dark screens and black on light ones. Missing file = same error dialog as SafeImage.
SafeImage {
    id: root
    property url file: ""
    property color tint: "white"
    source: String(file) === "" ? ""
            : "image://tint/" + String(tint).replace("#", "") + "/" + encodeURIComponent(String(file).replace(/^file:\/\//, ""))
}
