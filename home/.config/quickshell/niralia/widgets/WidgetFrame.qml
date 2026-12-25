pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import ".."

// One placed widget: position, shape, content, and the handles shown while editing.
Item {
    id: frame
    required property string widgetId
    required property var host
    readonly property var widget: WidgetStore.find(widgetId)
    readonly property var info: WidgetStore.info(widget?.type ?? "")
    readonly property string lookKey: WidgetStore.look(widget)?.key ?? ""
    readonly property bool editing: host.editing && !floating
    readonly property bool selected: editing && host.selected === widgetId
    readonly property int step: WidgetStore.step

    // Drawn above the windows by MascotLayer. The frame under them is only used while editing.
    property bool floating: false
    readonly property var cells: WidgetStore.cells(widget)
    readonly property int columnSpan: cells.w
    readonly property int rowSpan: cells.h
    readonly property int column: cells.x
    readonly property int row: cells.y
    property bool dragging: false
    property int dragColumn: 0
    property int dragRow: 0
    property int dragColumns: 1
    property int dragRows: 1

    x: (dragging ? dragColumn : column) * step
    y: (dragging ? dragRow : row) * step
    width: (dragging ? dragColumns : columnSpan) * step
    height: (dragging ? dragRows : rowSpan) * step
    Behavior on x { enabled: frame.editing; NumberAnimation { duration: Theme.time(90); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: frame.editing; NumberAnimation { duration: Theme.time(90); easing.type: Easing.OutCubic } }

    readonly property bool overlapped: host.overlaps(widget)
    readonly property bool covered: !floating && !editing && (WidgetStore.staysOnTop(widget) || overlapped && Settings.get("widgets.hideCovered") !== false)
    readonly property bool shown: opacity > 0
    readonly property alias hovered: hover.hovered
    readonly property bool wantsKeyboard: !editing && (content.item?.wantsKeyboard ?? false) && (hover.hovered || content.activeFocus)
    opacity: covered ? 0 : 1
    visible: shown
    Behavior on opacity { NumberAnimation { duration: Theme.time(170); easing.type: Easing.OutQuad } }

    HoverHandler { id: hover }

    WidgetCard {
        anchors { fill: parent; margins: frame.host.inset }
        shape: frame.widget?.shape ?? "synced"
        strength: frame.widget?.opacity ?? Settings.part("widgets", "opacity") / 100
    }
    // The drop shadow follows the drawn text and pictures, not the widget's rectangle.
    Item {
        id: canvas
        // Room for content that moves past the edge, which the layer would cut off.
        readonly property int spill: Math.max(32, Math.ceil(Math.min(frame.width, frame.height) * .12))
        anchors { fill: parent; margins: -spill }
        layer.enabled: content.shape === "shadow"
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: frame.widget?.opacity ?? Settings.part("widgets", "opacity") / 100
            shadowBlur: .5
            shadowHorizontalOffset: 3
            shadowVerticalOffset: 5
        }
        Loader {
            id: content
            readonly property string shape: frame.widget?.shape ?? "synced"
            readonly property bool boxless: shape === "bare" || shape === "shadow"
            readonly property real small: Math.min(frame.width, frame.height)
            anchors {
                fill: parent
                topMargin: canvas.spill + frame.host.inset + (boxless ? 0 : shape === "cookie" ? small * .13 : shape === "pill" ? Math.min(12, small * .12) : Math.min(16, small * .12))
                bottomMargin: anchors.topMargin
                leftMargin: canvas.spill + frame.host.inset + (boxless ? 0 : shape === "cookie" ? small * .13 : shape === "pill" && frame.width > frame.height
                                 ? Math.min(34, small * .26) : Math.min(20, small * .12))
                rightMargin: anchors.leftMargin
            }
            // Covered widgets are unloaded, so they cost nothing.
            active: frame.shown && !!frame.info
            source: frame.info?.source ?? ""
            onLoaded: item.frame = frame
        }
    }

    Rectangle {
        anchors { fill: parent; margins: 3 }
        visible: frame.editing
        radius: Theme.panelRadius
        color: moveArea.containsMouse && !frame.selected ? Qt.alpha(Theme.accent, .08) : "transparent"
        border.width: frame.selected ? 2 : 1
        border.color: Qt.alpha(Theme.accent, frame.selected ? 1 : .35)
    }
    MouseArea {
        id: moveArea
        anchors.fill: parent
        enabled: frame.editing
        visible: enabled
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property point grabbed
        onPressed: mouse => {
            frame.host.select(frame.widgetId);
            grabbed = mapToItem(frame.parent, mouse.x, mouse.y);
            frame.beginDrag();
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const at = mapToItem(frame.parent, mouse.x, mouse.y);
            frame.dragColumn = Math.max(0, Math.min(WidgetStore.columns - frame.dragColumns, frame.column + Math.round((at.x - grabbed.x) / frame.step)));
            frame.dragRow = Math.max(0, Math.min(WidgetStore.rows - frame.dragRows, frame.row + Math.round((at.y - grabbed.y) / frame.step)));
        }
        onReleased: frame.endDrag()
        onCanceled: frame.dragging = false
    }
    Rectangle {
        anchors { right: parent.right; bottom: parent.bottom }
        visible: frame.editing
        width: 22
        height: 22
        radius: Theme.cornerRadius
        color: Theme.accent
        NiraliaText { anchors.centerIn: parent; text: "\u{f045d}"; color: Theme.paper; font.pixelSize: 14 }
        MouseArea {
            anchors { fill: parent; margins: -4 }
            cursorShape: Qt.SizeFDiagCursor
            property point grabbed
            onPressed: mouse => {
                frame.host.select(frame.widgetId);
                grabbed = mapToItem(frame.parent, mouse.x, mouse.y);
                frame.beginDrag();
            }
            onPositionChanged: mouse => {
                const at = mapToItem(frame.parent, mouse.x, mouse.y);
                frame.dragColumns = Math.max(3, Math.min(WidgetStore.columns - frame.column, frame.columnSpan + Math.round((at.x - grabbed.x) / frame.step)));
                frame.dragRows = Math.max(3, Math.min(WidgetStore.rows - frame.row, frame.rowSpan + Math.round((at.y - grabbed.y) / frame.step)));
            }
            onReleased: frame.endDrag()
            onCanceled: frame.dragging = false
        }
    }

    function beginDrag(): void {
        dragColumn = column;
        dragRow = row;
        dragColumns = columnSpan;
        dragRows = rowSpan;
        dragging = true;
    }
    function endDrag(): void {
        if (dragColumn !== column || dragRow !== row || dragColumns !== columnSpan || dragRows !== rowSpan)
            WidgetStore.change(widgetId, {x: dragColumn, y: dragRow, w: dragColumns, h: dragRows});
        dragging = false;
    }
    function nudge(right: int, down: int): void {
        WidgetStore.change(widgetId, {x: Math.max(0, Math.min(WidgetStore.columns - columnSpan, column + right)),
                                      y: Math.max(0, Math.min(WidgetStore.rows - rowSpan, row + down)), w: columnSpan, h: rowSpan});
    }
}
