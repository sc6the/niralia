import QtQuick
import QtQuick.Layouts
import ".."

// A choice that shows what it looks like: a font, a mascot or a pointer.
NiraliaButton {
    id: tile
    property string sample
    property string family: Theme.family
    property int size: 16
    property url picture
    property string note
    property bool removable: false
    signal remove()
    Layout.fillWidth: true
    implicitHeight: 68
    contentItem: ColumnLayout {
        spacing: 2
        opacity: tile.note ? .5 : 1
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            NiraliaText {
                anchors.centerIn: parent
                visible: !!tile.sample
                horizontalAlignment: Text.AlignHCenter
                lineHeight: .8
                text: tile.sample
                font.family: tile.family
                font.pixelSize: tile.size
                color: tile.selected ? Theme.accent : Theme.ink
            }
            Image { anchors.centerIn: parent; source: tile.picture; height: 42; fillMode: Image.PreserveAspectFit; smooth: true; asynchronous: true }
        }
        NiraliaText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: tile.note || tile.text
            font.pixelSize: 11
            color: Theme.muted
        }
    }
    NiraliaButton {
        anchors { right: parent.right; top: parent.top }
        visible: tile.removable
        text: "×"
        font.pixelSize: 13
        padding: 3
        hint: "Remove"
        Accessible.name: "Remove " + tile.text
        onClicked: tile.remove()
    }
}
