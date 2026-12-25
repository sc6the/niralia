pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

// The history in the bar menu, grouped by program.
ColumnLayout {
    id: list
    required property date now
    spacing: 6
    readonly property var rows: {
        const groups = new Map();
        for (const entry of Notifications.history)
            groups.set(entry.app, (groups.get(entry.app) ?? []).concat(entry));
        const rows = [];
        for (const [app, entries] of groups) {
            rows.push({key: "app " + app, app: app || "Other", total: entries.length});
            rows.push(...entries);
        }
        return rows;
    }

    ConsoleRule { Layout.fillWidth: true; section: Notifications.silent ? "DO NOT DISTURB" : "RECENT MESSAGES" }
    RowLayout {
        Layout.fillWidth: true
        NiraliaButton {
            text: "[ Dismiss ]"
            enabled: Notifications.count > 0
            hint: "Remove all notifications"
            onClicked: Notifications.clear()
        }
        NiraliaButton {
            text: Notifications.silent ? "󰂛  Do not disturb" : "󰂚  Do not disturb"
            selected: Notifications.silent
            Accessible.checkable: true
            Accessible.checked: Notifications.silent
            onClicked: Notifications.toggleSilent()
        }
    }
    NiraliaText { visible: !Notifications.count; text: "All quiet  (´｡• ᵕ •｡`)"; color: Theme.muted }
    ListView {
        id: view
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 380)
        visible: count > 0
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: list.rows; objectProp: "key" }
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: Item {
            id: row
            required property var modelData
            readonly property bool heading: modelData.total !== undefined
            width: view.width
            height: heading ? 24 : texts.implicitHeight + 12

            Highlight { anchors.fill: parent; active: !row.heading && rowHover.hovered }
            HoverHandler { id: rowHover }
            NiraliaText {
                visible: row.heading
                anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 2 }
                text: row.heading ? row.modelData.app + (row.modelData.total > 1 ? "  " + row.modelData.total : "") : ""
                font.pixelSize: 12
                font.bold: true
                color: Theme.accent
            }
            ColumnLayout {
                id: texts
                visible: !row.heading
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 8; rightMargin: 12 }
                spacing: 1
                RowLayout {
                    Layout.fillWidth: true
                    NiraliaText {
                        Layout.fillWidth: true
                        text: row.modelData.summary ?? ""
                        font.pixelSize: 14
                        font.bold: true
                        color: row.modelData.critical ? Theme.danger : Theme.ink
                        elide: Text.ElideRight
                    }
                    NiraliaText {
                        visible: !rowHover.hovered
                        text: row.heading ? "" : Notifications.ago(row.modelData.time, list.now.getTime())
                        font.pixelSize: 12
                        color: Theme.muted
                    }
                    NiraliaButton {
                        visible: rowHover.hovered
                        text: "×"
                        font.pixelSize: 14
                        padding: 0
                        horizontalPadding: 5
                        Accessible.name: "Remove notification"
                        onClicked: Notifications.remove(row.modelData.key)
                    }
                }
                NiraliaText {
                    Layout.fillWidth: true
                    visible: !!text
                    text: Notifications.plain(row.modelData.body ?? "")
                    font.pixelSize: 13
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: Theme.muted
                }
                Flow {
                    Layout.fillWidth: true
                    visible: !row.heading && row.modelData.key in Notifications.live && row.modelData.actions.length > 0
                    spacing: 4
                    Repeater {
                        model: row.modelData.actions ?? []
                        NiraliaButton {
                            required property var modelData
                            text: modelData.text || "Open"
                            font.pixelSize: 12
                            padding: 3
                            selected: true
                            onClicked: Notifications.invoke(row.modelData.key, modelData.id)
                        }
                    }
                }
            }
        }
    }
}
