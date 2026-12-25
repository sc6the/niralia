pragma ComponentBehavior: Bound
import QtQuick
import ".."

WidgetBody {
    id: body
    readonly property var items: frame?.widget?.config?.items ?? []
    readonly property int finished: items.filter(item => item.done).length
    designWidth: 252
    designHeight: 230
    wantsKeyboard: true
    function toggle(index: int): void { save("items", items.map((item, at) => at === index ? {text: item.text, done: !item.done} : item)); }

    Item {
        id: header
        width: parent.width
        height: (body.look === "progress" ? 38 : 26) * body.u
        NiraliaText { text: "To-do"; color: Theme.accent; font.bold: true; font.pixelSize: body.px(16) }
        NiraliaText { anchors.right: parent.right; text: body.finished + "/" + body.items.length; color: Theme.muted; font.pixelSize: body.px(13) }
        Rectangle {
            visible: body.look === "progress"
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 6 * body.u }
            height: 5 * body.u
            radius: height / 2
            color: Qt.alpha(Theme.line, .55)
            Rectangle {
                width: body.items.length ? parent.width * body.finished / body.items.length : 0
                height: parent.height
                radius: parent.radius
                color: Theme.accent
                Behavior on width { NumberAnimation { duration: Theme.time(180); easing.type: Easing.OutCubic } }
            }
        }
    }
    ListView {
        anchors { top: header.bottom; bottom: entry.top; left: parent.left; right: parent.right; bottomMargin: 6 * body.u }
        clip: true
        model: body.items.length
        delegate: Item {
            id: row
            required property int index
            readonly property var item: body.items[index] ?? ({})
            width: ListView.view.width
            height: 28 * body.u
            HoverHandler { id: over }
            NiraliaText { id: box; anchors.verticalCenter: parent.verticalCenter; text: row.item.done ? "\u{f0135}" : "\u{f0131}"; color: row.item.done ? Theme.muted : Theme.accent; font.pixelSize: body.px(18) }
            NiraliaText {
                anchors { left: box.right; leftMargin: 8 * body.u; right: parent.right; rightMargin: 24 * body.u; verticalCenter: parent.verticalCenter }
                text: row.item.text ?? ""
                elide: Text.ElideRight
                font.strikeout: !!row.item.done
                color: row.item.done ? Theme.muted : Theme.ink
                font.pixelSize: body.px(14)
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: body.toggle(row.index) }
            NiraliaText {
                anchors { right: parent.right; rightMargin: 4 * body.u; verticalCenter: parent.verticalCenter }
                visible: over.hovered
                text: "\u{f0156}"
                color: Theme.muted
                font.pixelSize: body.px(15)
                MouseArea {
                    anchors { fill: parent; margins: -4 }
                    cursorShape: Qt.PointingHandCursor
                    onClicked: body.save("items", body.items.filter((item, at) => at !== row.index))
                }
            }
        }
    }
    WidgetField {
        id: entry
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        placeholderText: "Add a task"
        font.pixelSize: body.px(14)
        onAccepted: {
            if (text.trim())
                body.save("items", body.items.concat({text: text.trim(), done: false}));
            clear();
        }
    }
}
