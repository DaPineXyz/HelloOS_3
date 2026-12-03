import QtQuick 2.12

// An app's icon. If the app has none (or its file can't be read) the framework's own
// assets/def_icon.png is shown instead: no dialog for a missing app icon.
Item {
    id: root
    property string source: ""
    readonly property bool useDefault: String(source) === "" || own.status === Image.Error

    Image {
        id: own
        anchors.fill: parent
        source: root.source
        visible: !root.useDefault
        fillMode: Image.PreserveAspectFit
        smooth: true
    }
    SafeImage {                       // only the framework's own default can raise an error
        anchors.fill: parent
        visible: root.useDefault
        mandatory: root.useDefault
        resource: "Default app icon (framework/assets/def_icon.png)"
        source: root.useDefault ? Qt.resolvedUrl("assets/def_icon.png") : ""
        fillMode: Image.PreserveAspectFit
        smooth: true
    }
}
