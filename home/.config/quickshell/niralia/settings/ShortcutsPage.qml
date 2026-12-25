pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../widgets"

ColumnLayout {
    id: page
    readonly property var shortcuts: Settings.get("dock.shortcuts") ?? []
    property bool adding: false
    spacing: 4
    function save(list: var): void { Settings.set("dock.shortcuts", list); }
    function change(index: int, key: string, value: string): void {
        if (value && shortcuts[index]?.[key] !== value)
            save(shortcuts.map((entry, at) => at === index ? Object.assign({}, entry, {[key]: value}) : entry));
    }
    function move(index: int, by: int): void {
        const list = shortcuts.slice(), entry = list.splice(index, 1)[0];
        list.splice(index + by, 0, entry);
        save(list);
    }

    Repeater {
        model: page.shortcuts
        RowLayout {
            id: line
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 6
            WidgetField { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 18; text: line.modelData.icon; Accessible.name: "Icon"; onEditingFinished: page.change(line.index, "icon", text) }
            WidgetField { Layout.preferredWidth: 150; text: line.modelData.name; Accessible.name: "Name"; onEditingFinished: page.change(line.index, "name", text) }
            WidgetField { Layout.fillWidth: true; text: line.modelData.command; Accessible.name: "Command"; onEditingFinished: page.change(line.index, "command", text) }
            NiraliaButton { text: "󰁝"; enabled: line.index > 0; Accessible.name: "Move up"; onClicked: page.move(line.index, -1) }
            NiraliaButton { text: "󰁅"; enabled: line.index < page.shortcuts.length - 1; Accessible.name: "Move down"; onClicked: page.move(line.index, 1) }
            NiraliaButton { text: "×"; Accessible.name: "Remove " + line.modelData.name; onClicked: page.save(page.shortcuts.filter((entry, at) => at !== line.index)) }
        }
    }
    RowLayout {
        Layout.topMargin: 6
        NiraliaButton { text: "Add a program"; font.pixelSize: 14; selected: page.adding; onClicked: page.adding = !page.adding }
        NiraliaButton { text: "Add a command"; font.pixelSize: 14; onClicked: page.save(page.shortcuts.concat({icon: "󰆍", name: "New", command: "notify-send Hello"})) }
        NiraliaButton { visible: Settings.changed("dock.shortcuts"); text: "Reset"; font.pixelSize: 14; onClicked: Settings.reset("dock.shortcuts") }
    }
    WidgetField { id: filter; visible: page.adding; Layout.fillWidth: true; placeholderText: "Find a program" }
    Flow {
        visible: page.adding
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: !page.adding ? [] : [...DesktopEntries.applications.values].filter(app => !app.noDisplay && app.name.toLowerCase().includes(filter.text.toLowerCase()))
                       .sort((a, b) => a.name.localeCompare(b.name)).slice(0, 24)
            NiraliaButton {
                required property var modelData
                text: modelData.name
                font.pixelSize: 13
                padding: 5
                onClicked: {
                    page.adding = false;
                    page.save(page.shortcuts.concat({icon: "󰣆", name: modelData.name, command: "gtk-launch " + modelData.id.replace(/[^\w.@+-]/g, "\\$&")}));
                }
            }
        }
    }
    NiraliaText {
        Layout.fillWidth: true
        text: "Icons are Nerd Font symbols, which can be copied from nerdfonts.com/cheat-sheet."
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Theme.muted
    }
}
