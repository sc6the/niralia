pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import Quickshell
import Quickshell.Wayland
import ".."

// Holds all widgets. It lies under the windows, takes no space from them, and is only raised with the desktop.
PanelWindow {
    id: surface
    property bool editing: false
    property bool raised: false
    property bool overFullscreen: false
    // Windows of the workspace on screen, as sent by niri.
    property var windows: []
    // Taken from outside: the surface's own screen changes whenever it is shown or hidden.
    property var monitor: null
    property int outputWidth: 0
    property int outputHeight: 0
    property var workspace: null
    property bool overview: false
    // Without the bar. The surface has no size of its own until it is shown.
    property real usableHeight: outputHeight
    property string mascotId: "cat"
    property string selected: ""
    signal done()

    // While choosing a file the widgets step back under the windows, or they would cover the dialog.
    readonly property bool picking: picker.visible
    readonly property bool lifted: (raised || editing) && !picking
    function pickPicture(id: string, key: string): void {
        picker.widgetId = id;
        picker.key = key;
        picker.open();
    }
    FileDialog {
        id: picker
        property string widgetId: ""
        property string key: ""
        title: "Choose a picture or animation"
        nameFilters: ["Pictures (*.png *.apng *.gif *.webp *.jpg *.jpeg *.svg *.avif *.jxl *.bmp)", "All files (*)"]
        onAccepted: WidgetStore.configure(widgetId, key, decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }

    // Widgets sit as far apart as windows do.
    readonly property int gap: Settings.shared("gaps")
    readonly property int inset: Math.round(gap / 2)
    readonly property bool enabled: Settings.get("widgets.enabled") !== false
    readonly property var coveredAreas: raised || editing ? [] : tracker.areas
    function covers(x: real, y: real, w: real, h: real): bool {
        return coveredAreas.some(area => area[0] < x + w - 6 && x + 6 < area[0] + area[2]
                                 && area[1] < y + h - 6 && y + 6 < area[1] + area[3]);
    }
    function overlaps(widget: var): bool {
        const cells = WidgetStore.cells(widget), step = WidgetStore.step;
        return covers(cells.x * step + inset, cells.y * step + inset, cells.w * step, cells.h * step);
    }
    WindowTracker {
        id: tracker
        windows: surface.windows
        workspace: surface.workspace
        output: surface.monitor?.name ?? ""
        width: surface.outputWidth
        height: surface.usableHeight
        top: Settings.get("bar.position") === "top" ? surface.outputHeight - surface.usableHeight : 0
        gap: surface.gap
        active: !surface.raised && !surface.editing && !surface.overview && surface.enabled && WidgetStore.widgets.some(widget =>
            Settings.get("widgets.hideCovered") !== false && !WidgetStore.staysOnTop(widget) || widget.type === "mascot")
    }

    // Mascots. One that is on screen can say notifications, which are then not shown anywhere else.
    readonly property var speaker: editing || !enabled ? null : WidgetStore.widgets.find(widget => widget.type === "mascot"
        && WidgetStore.option(widget, "bubble") && (WidgetStore.staysOnTop(widget) || !overlaps(widget))) ?? null
    Binding { target: Notifications; property: "spoken"; value: surface.speaker !== null }
    // The mascot that was clicked.
    property string telling: ""
    readonly property var teller: editing || !enabled || !telling ? null : WidgetStore.find(telling)
    function tell(id: string): void {
        telling = WidgetStore.option(WidgetStore.find(id), "topic") === "none" ? "" : id;
        told.restart();
    }
    Timer { id: told; interval: 6000; onTriggered: surface.telling = "" }
    MascotLayer {
        screen: surface.monitor
        host: surface
    }

    function select(id: string): void {
        selected = id;
        editor.item?.closeGallery();
        keys.forceActiveFocus();
    }
    function frameOf(id: string): var {
        for (let i = 0; i < frames.count; i++)
            if (frames.itemAt(i)?.widgetId === id)
                return frames.itemAt(i);
        return null;
    }
    property int shownFrames: 0
    property bool typing: false
    function count(): void {
        let shown = 0, keyboard = false;
        for (let i = 0; i < frames.count; i++) {
            const frame = frames.itemAt(i);
            shown += frame?.shown || frame && !frame.covered ? 1 : 0;
            keyboard = keyboard || (frame?.wantsKeyboard ?? false);
        }
        shownFrames = shown;
        typing = keyboard;
    }

    visible: editing || shownFrames > 0 && enabled
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    WlrLayershell.namespace: "niralia-widgets"
    WlrLayershell.layer: !lifted ? WlrLayer.Bottom : overFullscreen ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: lifted ? WlrKeyboardFocus.Exclusive : typing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function measure(): void {
        // The first sizes arrive before the compositor has placed the surface.
        if (width < 400 || height < 300)
            return;
        usableHeight = height;
        WidgetStore.columns = Math.floor((width - inset * 2) / WidgetStore.step);
        WidgetStore.rows = Math.floor((height - inset * 2) / WidgetStore.step);
    }
    onWidthChanged: measure()
    onHeightChanged: measure()
    onEditingChanged: {
        selected = "";
        if (editing)
            keys.forceActiveFocus();
    }

    // A layer change only takes effect with the next frame, so change a pixel.
    Rectangle {
        width: 1
        height: 1
        color: !surface.lifted ? "#00000000" : surface.editing ? "#03000000" : surface.overFullscreen ? "#02000000" : "#01000000"
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (!surface.editing)
                return;
            const frame = surface.frameOf(surface.selected);
            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                if (editor.item?.galleryOpen) editor.item.closeGallery();
                else if (surface.selected) surface.selected = "";
                else surface.done();
            } else if (event.key === Qt.Key_Delete && frame) {
                WidgetStore.remove(surface.selected);
                surface.selected = "";
            } else if (event.key === Qt.Key_Left) frame?.nudge(-1, 0);
            else if (event.key === Qt.Key_Right) frame?.nudge(1, 0);
            else if (event.key === Qt.Key_Up) frame?.nudge(0, -1);
            else if (event.key === Qt.Key_Down) frame?.nudge(0, 1);
            else event.accepted = false;
        }
    }

    Loader {
        anchors.fill: parent
        active: surface.editing
        sourceComponent: Item {
            Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.paper, .35) }
            Repeater {
                model: Math.floor(WidgetStore.columns / 5) + 1
                Rectangle {
                    required property int index
                    x: surface.inset + index * 5 * WidgetStore.step
                    width: 1
                    height: parent.height
                    color: Qt.alpha(Theme.ink, .08)
                }
            }
            Repeater {
                model: Math.floor(WidgetStore.rows / 5) + 1
                Rectangle {
                    required property int index
                    y: surface.inset + index * 5 * WidgetStore.step
                    width: parent.width
                    height: 1
                    color: Qt.alpha(Theme.ink, .08)
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        onPressed: surface.select("")
    }

    Item {
        id: area
        anchors { fill: parent; margins: surface.inset }
        Repeater {
            id: frames
            model: ScriptModel { values: WidgetStore.ids }
            delegate: WidgetFrame {
                required property string modelData
                widgetId: modelData
                host: surface
                onShownChanged: surface.count()
                onCoveredChanged: surface.count()
                onWantsKeyboardChanged: surface.count()
            }
            onItemAdded: Qt.callLater(surface.count)
            onItemRemoved: Qt.callLater(surface.count)
        }
    }

    Loader {
        id: editor
        anchors.fill: parent
        active: surface.editing
        sourceComponent: WidgetEditor {
            host: surface
            onDone: surface.done()
        }
    }
}
