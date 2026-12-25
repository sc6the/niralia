import QtQuick
import QtQuick.Layouts

RowLayout {
    id: rule
    property string section
    spacing: 7

    NiraliaText {
        visible: !!rule.section
        text: "├─ " + rule.section + " "
        color: Theme.muted
        font.pixelSize: 11
        font.bold: true
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: rail.implicitHeight
        clip: true
        NiraliaText {
            id: rail
            text: "─".repeat(220)
            color: Theme.line
            font.pixelSize: 11
        }
    }

    NiraliaText { text: "┤"; color: Theme.line; font.pixelSize: 11 }
}
