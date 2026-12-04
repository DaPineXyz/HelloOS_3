import QtQuick 2.12

// A row of equal-width DevButtons. Set `labels`, mark one `current` (-1 = none) and react to picked(index).
Row {
    id: root
    property var labels: []
    property int current: -1
    signal picked(int index)
    spacing: 6
    Repeater {
        model: root.labels
        delegate: DevButton {
            width: (root.width - (root.labels.length - 1) * root.spacing) / root.labels.length
            text: modelData
            active: index === root.current
            onClicked: root.picked(index)
        }
    }
}
