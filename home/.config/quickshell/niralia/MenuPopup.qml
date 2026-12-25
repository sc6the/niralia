import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// A bar menu that grows out of the bar. The surface itself never resizes: the panel
// animates inside it, and the compositor blurs only the region the panel covers.
PanelWindow {
    id: popup
    property bool shown: false
    // The bar element this menu belongs to: its zone and its edges on the screen.
    property string zone: "center"
    property real ownerLeft: 0
    property real ownerRight: 0
    property int edgeOffset: 0
    readonly property bool below: Settings.get("bar.position") === "top"
    // Outer zones keep the menu at the end of the bar, unless it would miss its element.
    readonly property real panelX: {
        const space = screen?.width ?? 0, last = space - panelWidth - 12;
        const wanted = zone === "left" ? Math.max(12, ownerRight - panelWidth)
                     : zone === "right" ? Math.min(last, ownerLeft)
                     : (ownerLeft + ownerRight - panelWidth) / 2;
        return Math.round(Math.max(12, Math.min(last, wanted)));
    }
    property real panelWidth: 300
    property real panelHeight: 100
    property bool dense: false
    default property alias content: body.data

    readonly property int shadowPad: 24
    property real reveal: shown ? 1 : 0
    property real settledHeight: panelHeight

    Behavior on reveal {
        NumberAnimation { duration: Theme.time(popup.shown ? 240 : 160); easing.type: Easing.OutCubic }
    }
    Behavior on settledHeight {
        enabled: popup.reveal === 1
        NumberAnimation { duration: Theme.time(180); easing.type: Easing.OutCubic }
    }

    visible: shown || reveal > 0
    anchors { bottom: !below; top: below; left: true }
    margins { left: panelX - shadowPad; bottom: edgeOffset - shadowPad; top: edgeOffset - shadowPad }
    implicitWidth: panelWidth + 2 * shadowPad
    implicitHeight: Math.min((screen?.height ?? 720) - edgeOffset, Math.max(640, panelHeight + 80)) + shadowPad
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay

    mask: Region {
        x: frame.x
        y: frame.y
        width: popup.shown ? frame.width : 0
        height: frame.height
    }
    BackgroundEffect.blurRegion: Theme.blur("menus") ? blurred : null
    Region {
        id: blurred
        x: frame.x
        y: frame.y
        width: frame.width
        height: frame.height
        radius: Theme.panelRadius
    }

    // Shadow with the panel's shape cut out, so it doesn't darken the glass.
    Item {
        id: shadow
        anchors.fill: parent
        layer.enabled: true
        visible: false
        RectangularShadow {
            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height
            radius: Theme.panelRadius
            offset.y: 6
            blur: 26
            spread: 2
            color: Qt.rgba(0, 0, 0, (Theme.shadow("menus") ? .6 : 0) * popup.reveal)
        }
    }
    Item {
        id: cutout
        anchors.fill: parent
        layer.enabled: true
        visible: false
        Rectangle {
            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height
            radius: Theme.panelRadius
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: shadow
        autoPaddingEnabled: false
        maskEnabled: true
        maskInverted: true
        maskSource: cutout
        maskThresholdMin: .5
        maskSpreadAtMin: 1
    }

    Item {
        id: frame
        x: popup.shadowPad
        y: popup.below ? popup.shadowPad : popup.height - popup.shadowPad - height
        width: popup.panelWidth
        height: Math.round(popup.settledHeight * popup.reveal)
        clip: true

        GlassPanel {
            anchors.fill: parent
            dense: popup.dense
        }
        Item {
            id: body
            width: parent.width
            // Slides out from behind the bar.
            y: popup.below ? parent.height - height : 0
            height: popup.panelHeight
            opacity: popup.reveal
        }
    }
}
