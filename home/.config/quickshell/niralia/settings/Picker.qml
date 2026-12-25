pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import ".."

// A drop-down list for longer sets of options: [[value, label], …]
ComboBox {
    id: control
    property var options: []
    property var value
    signal chosen(var value)
    implicitWidth: 260
    implicitHeight: 32
    model: options.map(option => option[1])
    currentIndex: options.findIndex(option => option[0] === value)
    displayText: currentIndex < 0 ? "Not set" : currentText
    onActivated: index => {
        chosen(options[index][0]);
        // Follow the real value again instead of the click.
        currentIndex = Qt.binding(() => options.findIndex(option => option[0] === value));
    }
    font.family: Theme.family
    font.pixelSize: 14
    background: Highlight { active: true; focused: control.visualFocus; strength: control.hovered ? .3 : .22 }
    contentItem: NiraliaText { leftPadding: 10; rightPadding: 26; text: control.displayText; font: control.font; elide: Text.ElideRight }
    indicator: NiraliaText { x: control.width - width - 10; height: control.height; text: "󰅀"; color: Theme.muted }
    delegate: ItemDelegate {
        id: entry
        required property int index
        required property string modelData
        width: control.width - 8
        height: 32
        highlighted: control.highlightedIndex === index
        background: Highlight { active: entry.highlighted }
        contentItem: NiraliaText { text: entry.modelData; font: control.font; elide: Text.ElideRight; color: entry.index === control.currentIndex ? Theme.accent : Theme.ink }
    }
    popup: Popup {
        y: control.height + 4
        width: control.width
        height: Math.min(contentItem.implicitHeight + 8, 300)
        padding: 4
        background: Rectangle { color: Theme.surface; radius: Theme.cornerRadius; border.color: Theme.line }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
        }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
