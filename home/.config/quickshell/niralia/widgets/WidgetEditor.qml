pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../settings"

// Toolbar, widget gallery, and the settings of the selected widget.
Item {
    id: editor
    required property var host
    property bool galleryOpen: false
    readonly property var widget: WidgetStore.find(host.selected)
    readonly property var info: WidgetStore.info(widget?.type ?? "")
    signal done()
    function closeGallery(): void { galleryOpen = false; }

    component Heading: NiraliaText {
        color: Theme.muted
        font.pixelSize: 12
    }
    component Chip: NiraliaButton {
        font.pixelSize: 13
        padding: 6
        horizontalPadding: 9
    }
    // Swallows clicks, so they do not reach the widgets underneath.
    component Sheet: GlassPanel {
        color: Qt.alpha(Theme.paper, .97)
        MouseArea { anchors.fill: parent }
    }

    Sheet {
        id: toolbar
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
        width: tools.implicitWidth + 16
        height: tools.implicitHeight + 16
        Row {
            id: tools
            anchors.centerIn: parent
            spacing: 6
            NiraliaButton {
                text: "\u{f0415} Add widget"
                selected: editor.galleryOpen
                onClicked: { editor.host.selected = ""; editor.galleryOpen = !editor.galleryOpen; }
            }
            NiraliaButton {
                property bool asked: false
                text: asked ? "Really reset?" : "\u{f0450} Reset"
                hint: "Go back to the default widgets"
                onClicked: {
                    if (asked) { editor.host.selected = ""; WidgetStore.reset(); }
                    asked = !asked;
                }
                onHoveredChanged: if (!hovered) asked = false
            }
            NiraliaButton { text: "\u{f012c} Done"; onClicked: editor.done() }
        }
    }

    Sheet {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: toolbar.top; bottomMargin: 10 }
        visible: editor.galleryOpen
        width: cards.implicitWidth + 24
        height: cards.implicitHeight + 24
        GridLayout {
            id: cards
            anchors.centerIn: parent
            columns: 5
            columnSpacing: 6
            rowSpacing: 6
            Repeater {
                model: WidgetStore.catalog
                NiraliaButton {
                    id: entry
                    required property var modelData
                    Layout.preferredWidth: 124
                    Layout.preferredHeight: 84
                    text: modelData.name
                    contentItem: Item {
                        Column {
                            anchors.centerIn: parent
                            spacing: 4
                            NiraliaText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: entry.modelData.icon
                                color: Theme.accent
                                font.pixelSize: 26
                            }
                            NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: entry.text; font.pixelSize: 13 }
                            Heading {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: entry.modelData.looks.length + " styles"
                                font.pixelSize: 11
                            }
                        }
                    }
                    onClicked: {
                        const id = WidgetStore.add(modelData.type);
                        editor.host.select(id);
                    }
                }
            }
        }
    }

    Sheet {
        id: inspector
        readonly property var target: {
            WidgetStore.ids;
            return editor.widget ? editor.host.frameOf(editor.host.selected) : null;
        }
        visible: !!target && !target.dragging
        width: 300
        height: form.implicitHeight + 28
        readonly property real edge: (target?.x ?? 0) + editor.host.inset
        x: {
            const right = edge + (target?.width ?? 0) + 8;
            if (right + width <= editor.width - 8) return right;
            if (edge - width - 8 >= 8) return edge - width - 8;
            return Math.max(8, Math.min(editor.width - width - 8, edge + ((target?.width ?? 0) - width) / 2));
        }
        y: Math.max(8, Math.min(editor.height - height - 80, (target?.y ?? 0) + editor.host.inset))

        ColumnLayout {
            id: form
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 7
            NiraliaText {
                text: (editor.info?.icon ?? "") + "  " + (editor.info?.name ?? "")
                color: Theme.accent
                font.bold: true
            }
            Heading { text: "Style" }
            Flow {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: editor.info?.looks ?? []
                    Chip {
                        required property var modelData
                        text: modelData.name
                        selected: WidgetStore.look(editor.widget)?.key === modelData.key
                        onClicked: WidgetStore.setLook(editor.widget.id, modelData.key)
                    }
                }
            }
            Heading { text: "Shape" }
            Flow {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: WidgetStore.shapes
                    Chip {
                        required property var modelData
                        text: modelData.name
                        selected: editor.widget?.shape === modelData.key
                        onClicked: WidgetStore.change(editor.widget.id, {shape: modelData.key})
                    }
                }
            }
            Heading { text: editor.widget?.shape === "shadow" ? "Shadow" : "Background"; visible: editor.widget?.shape !== "bare" }
            NiraliaSlider {
                Layout.fillWidth: true
                visible: editor.widget?.shape !== "bare"
                Accessible.name: editor.widget?.shape === "shadow" ? "Shadow strength" : "Background strength"
                from: 10
                to: 100
                stepSize: 5
                value: Math.round((editor.widget?.opacity ?? Settings.part("widgets", "opacity") / 100) * 100)
                onMoved: WidgetStore.change(editor.widget.id, {opacity: value / 100})
            }
            Repeater {
                // Rebuilt only for another widget or look, so typing does not lose the cursor.
                model: ScriptModel {
                    values: (editor.info?.options ?? []).filter(entry => (!entry.look || entry.look === WidgetStore.look(editor.widget)?.key)
                                                                          && (!entry.when || WidgetStore.option(editor.widget, entry.when[0]) === entry.when[1]))
                                                        .map(entry => editor.widget.id + " " + entry.key)
                }
                ColumnLayout {
                    id: setting
                    required property string modelData
                    readonly property string widgetId: modelData.split(" ")[0]
                    readonly property string key: modelData.split(" ")[1]
                    readonly property var entry: WidgetStore.info(WidgetStore.find(widgetId)?.type ?? "")?.options?.find(option => option.key === key) ?? ({})
                    readonly property var value: WidgetStore.option(WidgetStore.find(widgetId), key)
                    Layout.fillWidth: true
                    spacing: 3
                    Heading { text: setting.entry.name + (setting.entry.kind === "number" ? ": " + setting.value : ""); visible: setting.entry.kind !== "toggle" }
                    Chip {
                        visible: setting.entry.kind === "toggle"
                        text: (setting.value ? "\u{f0135} " : "\u{f0131} ") + (setting.entry.name ?? "")
                        selected: !!setting.value
                        onClicked: WidgetStore.configure(setting.widgetId, setting.key, !setting.value)
                    }
                    NiraliaSlider {
                        Layout.fillWidth: true
                        visible: setting.entry.kind === "number"
                        from: setting.entry.from ?? 0
                        to: setting.entry.to ?? 1
                        value: Number(setting.value) || 0
                        onMoved: WidgetStore.configure(setting.widgetId, setting.key, value)
                    }
                    Chip {
                        visible: setting.entry.kind === "file"
                        text: "\u{f0256} Choose file"
                        onClicked: editor.host.pickPicture(setting.widgetId, setting.key)
                    }
                    Picker {
                        Layout.fillWidth: true
                        visible: setting.entry.kind === "choice"
                        Accessible.name: setting.entry.name ?? ""
                        options: setting.entry.choices ?? []
                        value: setting.value
                        popup.margins: 8
                        onChosen: value => WidgetStore.configure(setting.widgetId, setting.key, value)
                    }
                    WidgetField {
                        id: field
                        readonly property string saved: String(setting.value ?? "")
                        onSavedChanged: if (!activeFocus) text = saved
                        Layout.fillWidth: true
                        visible: setting.entry.kind === "text" || setting.entry.kind === "file"
                        Accessible.name: setting.entry.name ?? ""
                        Component.onCompleted: text = setting.value ?? ""
                        onEditingFinished: if (visible && text !== setting.value) WidgetStore.configure(setting.widgetId, setting.key, text.trim())
                        Keys.onEscapePressed: editor.host.select(setting.widgetId)
                    }
                }
            }
            RowLayout {
                Layout.topMargin: 4
                spacing: 4
                Chip { text: "\u{f018f}"; hint: "Duplicate"; Accessible.name: hint; onClicked: editor.host.select(WidgetStore.duplicate(editor.widget.id)) }
                Chip { text: "\u{f005d}"; hint: "Bring to front"; Accessible.name: hint; onClicked: WidgetStore.restack(editor.widget.id, true) }
                Chip { text: "\u{f0045}"; hint: "Send to back"; Accessible.name: hint; onClicked: WidgetStore.restack(editor.widget.id, false) }
                Item { Layout.fillWidth: true }
                Chip {
                    text: "\u{f01b4} Remove"
                    onClicked: { const id = editor.widget.id; editor.host.select(""); WidgetStore.remove(id); }
                }
            }
        }
    }
}
