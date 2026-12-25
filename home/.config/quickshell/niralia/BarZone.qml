pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// One third of the bar. Elements keep their state when they are moved within it.
Row {
    id: zone
    required property var bar
    required property string name
    readonly property var keys: bar.shownLayout[name]
    spacing: name === "left" ? 5 : 3

    function itemFor(key: string): Item {
        const index = keys.indexOf(key);
        return index < 0 ? null : items.itemAt(index);
    }
    readonly property alias count: items.count
    function itemAt(index: int): Item { return items.itemAt(index); }
    // Width without the elements that adapt to the space that is left.
    readonly property real fixedWidth: {
        let total = 0;
        for (const child of children)
            if (child.key !== undefined && child.visible && !child.flexible)
                total += child.width + spacing;
        return total;
    }

    Repeater {
        id: items
        model: ScriptModel { values: zone.keys }
        Item {
            id: slot
            required property string modelData
            readonly property string key: modelData
            readonly property bool flexible: key === "title" || key === "dock"
            readonly property bool dragged: zone.bar.dragKey === key
            anchors.verticalCenter: parent?.verticalCenter
            width: loader.width
            height: loader.height
            visible: loader.item?.useful ?? true
            opacity: dragged ? .35 : 1

            Loader {
                id: loader
                sourceComponent: zone.bar.elements.find(slot.key)?.component ?? null
            }
            HoverHandler {
                onHoveredChanged: zone.bar.hoverKey(slot.key, hovered)
            }
            Rectangle {
                visible: zone.bar.editing
                anchors { fill: parent; margins: -1 }
                radius: Theme.inner("bar")
                color: Qt.alpha(Theme.accent, slot.dragged ? .25 : .07)
                border.color: Qt.alpha(Theme.accent, slot.dragged ? 1 : .55)
            }
        }
    }
}
