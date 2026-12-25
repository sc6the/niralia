pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Over all windows: the speech bubble, and the mascots that stay on top.
PanelWindow {
    id: layer
    required property var host
    readonly property var onTop: host.editing || !host.enabled ? [] : WidgetStore.widgets.filter(widget => WidgetStore.staysOnTop(widget))

    visible: onTop.length > 0 || bubble.visible || bubble.wanted
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    WlrLayershell.namespace: "niralia-mascot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Clicks pass through, except on the bubble and on a mascot with no window behind it.
    mask: Region { regions: touch.instances }
    Variants {
        id: touch
        model: [-1, ...Array(mascots.count).keys()]
        delegate: Region {
            required property int modelData
            readonly property var mascot: modelData < 0 ? null : mascots.itemAt(modelData)
            item: modelData < 0 ? (bubble.visible ? bubble : null) : mascot && !mascot.overlapped ? mascot : null
        }
    }

    Item {
        anchors { fill: parent; margins: layer.host.inset }
        Repeater {
            id: mascots
            model: ScriptModel { values: layer.onTop.map(widget => widget.id) }
            WidgetFrame {
                required property string modelData
                widgetId: modelData
                host: layer.host
                floating: true
            }
        }
    }
    MascotBubble {
        id: bubble
        host: layer.host
    }
}
