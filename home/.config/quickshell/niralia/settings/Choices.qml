pragma ComponentBehavior: Bound
import QtQuick
import ".."

// A few options side by side: [[value, label], …]
Row {
    id: choices
    property var options: []
    property var value
    signal chosen(var value)
    spacing: 4
    Repeater {
        model: choices.options
        NiraliaButton {
            required property var modelData
            text: modelData[1]
            font.pixelSize: 14
            padding: 6
            selected: choices.value === modelData[0]
            Accessible.checkable: true
            Accessible.checked: selected
            onClicked: choices.chosen(modelData[0])
        }
    }
}
