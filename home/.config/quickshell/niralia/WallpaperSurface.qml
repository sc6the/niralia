import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: surface
    required property ShellScreen modelData
    readonly property string motionStatus: !Theme.palette.motion ? "" : Theme.motionPaused || covered ? "paused"
        : motionLayer.item?.playbackError ? "error" : motionLayer.item?.ready && motionLayer.item?.playing ? "playing" : "starting"
    readonly property string motionError: motionLayer.item?.playbackError ?? ""
    readonly property int motionPosition: motionLayer.item?.position ?? 0

    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    // Raised over the windows to show the desktop. It takes the keyboard too, so nothing is typed into a hidden window.
    property bool raised: false
    property bool overFullscreen: false
    property bool takesKeyboard: true
    property bool overview: false
    // A window as wide as the screen leaves only the gaps around it.
    property bool overMaximized: false
    // A video stops behind a fullscreen window, and to save power behind a maximized one.
    readonly property bool covered: !raised && !overview
        && (overFullscreen || overMaximized && PowerProfiles.profile === PowerProfile.PowerSaver)
    WlrLayershell.layer: !raised ? WlrLayer.Background : overFullscreen ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: raised && takesKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "niralia-wallpaper"
    // Clicks pass through a wallpaper in the background, but must not reach windows hidden behind it.
    mask: raised ? null : clickThrough
    Region { id: clickThrough }
    color: Theme.paper

    // A layer change only takes effect with the next frame, and a still wallpaper draws none, so change a pixel.
    Rectangle {
        z: 1
        width: 1
        height: 1
        color: !surface.raised ? "#00000000" : surface.overFullscreen ? "#02000000" : "#01000000"
    }

    Item {
        id: layers
        anchors.fill: parent
        property int active: -1
        function updateWallpaper() {
            const wallpaper = Theme.palette.wallpaper || Quickshell.shellPath("niralia.png");
            const next = active === 0 ? overlay : base;
            if ((active === 0 && String(base.source) === wallpaper)
                    || (active === 1 && String(overlay.source) === wallpaper))
                return;
            next.source = wallpaper;
        }
        Component.onCompleted: updateWallpaper()
        Connections {
            target: Theme
            function onPaletteChanged() { layers.updateWallpaper(); }
        }

        Image {
            id: base
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: Math.ceil(width * surface.modelData.devicePixelRatio)
            onStatusChanged: if (status === Image.Ready && layers.active !== 0) layers.active = 0
        }

        Image {
            id: overlay
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: Math.ceil(width * surface.modelData.devicePixelRatio)
            opacity: layers.active === 1 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.time(430); easing.type: Easing.InOutCubic } }
            onStatusChanged: if (status === Image.Ready && layers.active !== 1) layers.active = 1
        }
        Loader {
            id: motionLayer
            anchors.fill: parent
            active: !!Theme.palette.motion && !Theme.motionPaused
            sourceComponent: MotionWallpaper {
                clip: Theme.palette.motion || ""
                covered: surface.covered
            }
            opacity: item?.ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.time(300) } }
        }
    }
}
