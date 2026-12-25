pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

ColumnLayout {
    id: page
    required property var shell
    spacing: 6
    component Tile: NiraliaButton {
        id: tile
        property string sample
        property string family: Theme.family
        property int size: 16
        Layout.fillWidth: true
        implicitHeight: 66
        contentItem: ColumnLayout {
            spacing: 2
            NiraliaText {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: 30
                horizontalAlignment: Text.AlignHCenter
                lineHeight: .8
                text: tile.sample
                font.family: tile.family
                font.pixelSize: tile.size
                color: tile.selected ? Theme.accent : Theme.ink
            }
            NiraliaText { Layout.alignment: Qt.AlignHCenter; text: tile.text; font.pixelSize: 11; color: Theme.muted }
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        uniformCellWidths: true
        Repeater {
            model: Theme.fontPacks
            Tile {
                required property var modelData
                text: modelData.name
                sample: "Aa"
                size: 22
                family: modelData.ui
                selected: Theme.fontPack === modelData.name
                onClicked: Quickshell.execDetached([Theme.cli, "font", modelData.name])
            }
        }
    }
    GridLayout {
        Layout.fillWidth: true
        Layout.topMargin: 8
        columns: 4
        uniformCellWidths: true
        Repeater {
            model: page.shell.bar?.mascotOptions ?? []
            Tile {
                required property var modelData
                text: modelData.name
                sample: (modelData.ears ? modelData.ears + "\n" : "") + modelData.rest
                selected: page.shell.bar?.selectedMascot === modelData.key
                onClicked: page.shell.bar.selectMascot(modelData.key)
            }
        }
    }
}
