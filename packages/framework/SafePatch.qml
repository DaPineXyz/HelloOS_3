import QtQuick 2.12

// Stretchable PNG (a 9-patch with its 1px border stripped; set `border` to its margins).
// Like SafeImage it never falls back to code-drawn art: a missing file draws nothing
// and raises an error dialog (once per `resource` name).
BorderImage {
    id: root
    property string resource: "Image"

    onStatusChanged: if (status === BorderImage.Error) fail(String(source) + "\n(file not found or unreadable)")
    Component.onCompleted: if (String(source) === "") fail("no file was specified")

    function fail(why) {
        pkgs.reportError("res:" + resource, "Missing resource", resource + " could not be loaded:\n" + why)
    }
}
