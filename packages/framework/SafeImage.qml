import QtQuick 2.12

// An Image that never falls back to code-drawn art. If the file is missing,
// unreadable, or no file was given, nothing is drawn and the system shows an
// error dialog (once per `resource` name).
Image {
    id: root
    property string resource: "Image"   // human name used in the dialog, e.g. "Battery icon"
    property bool mandatory: true       // false: an empty source is fine (nothing to show)

    onStatusChanged: if (status === Image.Error) fail(String(source) + "\n(file not found or unreadable)")
    Component.onCompleted: if (mandatory && String(source) === "") fail("no file was specified")

    function fail(why) {
        pkgs.reportError("res:" + resource, "Missing resource", resource + " could not be loaded:\n" + why)
    }
}
