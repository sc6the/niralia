pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

GridLayout {
    id: page
    required property var shell
    columns: 4
    uniformCellWidths: true
    Repeater {
        model: page.shell.bar?.mascotOptions ?? []
        SampleTile {
            required property var modelData
            text: modelData.name
            sample: (modelData.ears ? modelData.ears + "\n" : "") + modelData.rest
            selected: page.shell.bar?.selectedMascot === modelData.key
            onClicked: page.shell.bar.selectMascot(modelData.key)
        }
    }
}
