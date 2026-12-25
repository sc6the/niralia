import QtQuick
import Quickshell.Services.Pipewire
import ".."

WidgetBody {
    id: body
    readonly property bool microphone: !!option("microphone")
    readonly property var device: microphone ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
    readonly property var audio: device?.audio ?? null
    readonly property real volume: audio?.volume ?? 0
    readonly property bool muted: audio?.muted ?? true
    readonly property string icon: microphone ? (muted ? "\u{f036d}" : "\u{f036c}") : muted ? "\u{f075f}" : "\u{f057e}"
    designWidth: look === "slider" ? 220 : look === "dial" ? 130 : 44
    designHeight: look === "slider" ? 46 : look === "dial" ? 130 : 210
    PwObjectTracker { objects: body.device ? [body.device] : [] }
    function set(value: real): void { if (audio) { audio.volume = Math.max(0, Math.min(1, value)); audio.muted = false; } }

    component Mute: NiraliaButton {
        id: mute
        text: body.icon
        contentItem: NiraliaText { text: mute.text; font: mute.font; color: mute.enabled ? Theme.ink : Theme.muted; horizontalAlignment: Text.AlignHCenter }
        Accessible.name: body.muted ? "Unmute" : "Mute"
        font.pixelSize: body.px(22)
        padding: 4 * body.u
        horizontalPadding: 6 * body.u
        onClicked: if (body.audio) body.audio.muted = !body.audio.muted
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => body.set(body.volume + event.angleDelta.y / 120 * .05)
    }

    Row {
        visible: body.look === "slider"
        anchors.fill: parent
        spacing: 6 * body.u
        Mute { id: side; anchors.verticalCenter: parent.verticalCenter }
        Item {
            width: parent.width - side.width - amount.width - 2 * parent.spacing
            height: parent.height
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 12 * body.u
                radius: height / 2
                color: Qt.alpha(Theme.line, .55)
                Rectangle { width: Math.max(parent.height, parent.width * Math.min(1, body.volume)); height: parent.height; radius: parent.radius; color: body.muted ? Theme.line : Theme.accent }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: mouse => body.set(mouse.x / width)
                onPositionChanged: mouse => body.set(mouse.x / width)
            }
        }
        NiraliaText { id: amount; anchors.verticalCenter: parent.verticalCenter; width: 42 * body.u; horizontalAlignment: Text.AlignRight; text: Math.round(body.volume * 100) + "%"; font.pixelSize: body.px(13) }
    }
    WidgetRing {
        id: dial
        visible: body.look === "dial"
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        thickness: 10 * body.u
        start: 135
        sweep: 270
        value: body.volume
        color: body.muted ? Theme.line : Theme.accent
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function turn(mouse: var): void {
                const angle = (Math.atan2(mouse.y - height / 2, mouse.x - width / 2) * 180 / Math.PI + 360 - 135 + 360) % 360;
                body.set(angle > 315 ? 0 : Math.min(1, angle / 270));
            }
            onPressed: mouse => turn(mouse)
            onPositionChanged: mouse => turn(mouse)
        }
        Column {
            anchors.centerIn: parent
            Mute { anchors.horizontalCenter: parent.horizontalCenter }
            NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(body.volume * 100) + "%"; font.pixelSize: body.px(14) }
        }
    }
    Item {
        visible: body.look === "column"
        anchors.fill: parent
        Rectangle {
            id: track
            anchors { top: parent.top; topMargin: 8 * body.u; bottom: lower.top; bottomMargin: 6 * body.u; horizontalCenter: parent.horizontalCenter }
            width: 16 * body.u
            radius: width / 2
            color: Qt.alpha(Theme.line, .55)
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(width, parent.height * Math.min(1, body.volume)); radius: parent.radius; color: body.muted ? Theme.line : Theme.accent }
            MouseArea {
                anchors { fill: parent; margins: -8 }
                cursorShape: Qt.PointingHandCursor
                onPressed: mouse => body.set(1 - (mouse.y - 8) / track.height)
                onPositionChanged: mouse => body.set(1 - (mouse.y - 8) / track.height)
            }
        }
        Mute { id: lower; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } }
    }
}
