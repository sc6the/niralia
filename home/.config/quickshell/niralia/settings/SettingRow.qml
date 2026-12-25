pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../widgets"

// One line of a settings page, described by an entry of SettingPages.
Item {
    id: row
    required property var entry
    readonly property string path: entry.path ?? ""
    readonly property var value: entry.read ? entry.read() : path ? Settings.get(path) : undefined
    readonly property string hint: typeof entry.hint === "function" ? entry.hint() : entry.hint ?? ""
    readonly property bool usable: entry.enabled ? entry.enabled() : true
    readonly property bool wide: entry.type === "page"
    function write(value: var): void {
        if (entry.write) entry.write(value);
        else Settings.set(path, value);
    }
    width: parent?.width ?? 0
    implicitHeight: entry.type === "section" ? 40 : wide ? custom.implicitHeight + 8 : Math.max(46, labels.implicitHeight + 14)
    visible: entry.when ? entry.when() : true

    RowLayout {
        visible: row.entry.type === "section"
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 6 }
        ConsoleRule { Layout.fillWidth: true; section: (row.entry.name ?? "").toUpperCase() }
    }
    Loader {
        id: custom
        active: row.wide
        width: parent.width
        sourceComponent: row.entry.component ?? null
    }

    RowLayout {
        visible: !row.wide && row.entry.type !== "section"
        anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
        spacing: 12
        ColumnLayout {
            id: labels
            Layout.fillWidth: true
            spacing: 1
            NiraliaText {
                Layout.fillWidth: true
                text: row.entry.name ?? ""
                font.pixelSize: 15
                elide: Text.ElideRight
                color: row.usable ? Theme.ink : Theme.muted
            }
            NiraliaText {
                Layout.fillWidth: true
                visible: !!text
                text: row.hint
                font.pixelSize: 12
                color: Theme.muted
                wrapMode: Text.Wrap
            }
        }
        NiraliaButton {
            visible: !!row.path && Settings.changed(row.path)
            text: "󰕌"
            font.pixelSize: 14
            padding: 4
            hint: "Back to the default"
            Accessible.name: "Reset " + row.entry.name
            onClicked: Settings.reset(row.path)
        }
        Loader {
            enabled: row.usable
            sourceComponent: ({switch: toggle, slider: slider, choice: choice, picker: picker, text: field, button: button})[row.entry.type] ?? null
        }
    }

    Component {
        id: toggle
        Toggle {
            checked: row.value === true
            Accessible.name: row.entry.name
            onToggled: {
                row.write(checked);
                checked = Qt.binding(() => row.value === true);
            }
        }
    }
    Component {
        id: slider
        RowLayout {
            spacing: 10
            NiraliaSlider {
                id: control
                implicitWidth: 220
                from: row.entry.from
                to: row.entry.to
                stepSize: row.entry.step ?? 1
                snapMode: NiraliaSlider.SnapAlways
                Accessible.name: row.entry.name
                value: row.value ?? from
                onMoved: row.write(Math.round(value))
                // Moving the handle breaks the binding, so it is set again when the setting changes elsewhere.
                Connections {
                    target: row
                    function onValueChanged() { if (!control.pressed) control.value = row.value ?? control.from; }
                }
            }
            NiraliaText {
                Layout.preferredWidth: 74
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 14
                color: Theme.muted
                text: row.entry.zero && control.value === 0 ? row.entry.zero : Math.round(control.value) + (row.entry.unit ?? "")
            }
        }
    }
    Component {
        id: choice
        Choices { options: row.entry.options; value: row.value; onChosen: value => row.write(value) }
    }
    Component {
        id: picker
        Picker { options: row.entry.options; value: row.value; onChosen: value => row.write(value) }
    }
    Component {
        id: field
        WidgetField {
            implicitWidth: 260
            text: row.value ?? ""
            placeholderText: row.entry.placeholder ?? ""
            onEditingFinished: if (text !== row.value) row.write(text)
        }
    }
    Component {
        id: button
        NiraliaButton { text: row.entry.label; selected: true; font.pixelSize: 14; onClicked: row.entry.run() }
    }
}
