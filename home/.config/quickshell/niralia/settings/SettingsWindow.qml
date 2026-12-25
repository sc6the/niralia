pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import ".."
import "../widgets"

FloatingWindow {
    id: window
    required property var shell
    property string page: "look"
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var current: pages.list.find(entry => entry.key === page) ?? pages.list[0]
    // While searching, matching rows of every page under the page's name.
    readonly property var rows: {
        if (!query)
            return current.rows;
        const found = [];
        for (const entry of pages.list) {
            const matches = entry.rows.filter(row => row.type !== "section" && (!row.when || row.when())
                && [entry.name, row.name, row.words, typeof row.hint === "string" ? row.hint : ""].join(" ").toLowerCase().includes(query));
            if (matches.length)
                found.push({type: "section", name: entry.name}, ...matches);
        }
        return found;
    }
    title: "Niralia Settings"
    implicitWidth: 980
    implicitHeight: 700
    minimumSize: Qt.size(720, 460)
    color: Theme.panel("windows")

    SettingPages { id: pages; shell: window.shell }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: search.text ? search.clear() : window.visible = false

        ColumnLayout {
            id: sidebar
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 16 }
            width: 200
            spacing: 2
            NiraliaText { text: "┌─ NIRALIA"; color: Theme.accent; font.bold: true; Layout.bottomMargin: 6 }
            WidgetField {
                id: search
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                placeholderText: "Search"
                Accessible.name: "Search settings"
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: pages.list
                delegate: NiraliaButton {
                    id: tab
                    required property var modelData
                    width: ListView.view.width
                    text: modelData.name
                    selected: !window.query && window.page === modelData.key
                    contentItem: Row {
                        spacing: 12
                        NiraliaText { width: 20; text: tab.modelData.icon; color: tab.selected ? Theme.accent : Theme.muted; horizontalAlignment: Text.AlignHCenter }
                        NiraliaText { text: tab.text; font.pixelSize: 15; color: tab.selected ? Theme.accent : Theme.ink }
                    }
                    onClicked: {
                        search.clear();
                        window.page = modelData.key;
                        content.contentY = 0;
                    }
                }
            }
        }
        Rectangle { anchors { left: sidebar.right; leftMargin: 12; top: parent.top; bottom: parent.bottom; margins: 16 } width: 1; color: Theme.line; opacity: .5 }

        RowLayout {
            id: heading
            anchors { left: sidebar.right; right: parent.right; top: parent.top; leftMargin: 30; rightMargin: 22; topMargin: 14 }
            height: 34
            NiraliaText {
                Layout.fillWidth: true
                text: window.query ? "Search" : window.current.name
                font.pixelSize: 22
                font.bold: true
            }
            NiraliaButton {
                readonly property var paths: window.current.rows.map(row => row.path).filter(path => path && Settings.changed(path))
                visible: !window.query && paths.length > 0
                text: "Reset page"
                font.pixelSize: 13
                onClicked: { for (const path of paths) Settings.reset(path); }
            }
            NiraliaButton { text: "×"; Accessible.name: "Close"; onClicked: window.visible = false }
        }
        Flickable {
            id: content
            anchors { left: sidebar.right; right: parent.right; top: heading.bottom; bottom: parent.bottom; leftMargin: 24; topMargin: 8 }
            contentHeight: list.implicitHeight + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            Column {
                id: list
                width: content.width - 22
                Repeater {
                    model: window.rows
                    SettingRow {
                        required property var modelData
                        entry: modelData
                    }
                }
                NiraliaText {
                    visible: window.query && !window.rows.length
                    text: "Nothing found  (・_・)"
                    color: Theme.muted
                    topPadding: 20
                }
            }
        }
    }
}
