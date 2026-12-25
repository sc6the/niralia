pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import ".."

WidgetBody {
    id: body
    readonly property var player: WidgetPlayer.player
    readonly property url artwork: player?.trackArtUrl ?? ""
    property real playhead: 0
    designWidth: look === "card" ? 356 : look === "cover" ? 196 : 228
    designHeight: look === "card" ? 116 : look === "cover" ? 262 : 228

    function readPosition(): void { playhead = player?.length > 0 ? Math.min(1, player.position / player.length) : 0; }
    onPlayerChanged: readPosition()
    Component.onCompleted: readPosition()
    Timer { interval: 1000; repeat: true; running: WidgetPlayer.playing && body.look !== "vinyl"; triggeredOnStart: true; onTriggered: body.readPosition() }

    // Artwork cut to rounded corners or a circle.
    component Cover: Item {
        id: cover
        property real corner: Theme.cornerRadius
        Rectangle {
            anchors.fill: parent
            radius: cover.corner
            color: Qt.alpha(Theme.line, .55)
            NiraliaText { anchors.centerIn: parent; text: "\u{f075a}"; color: Theme.accent; font.pixelSize: Math.max(8, parent.width * .4) }
        }
        Image {
            id: art
            anchors.fill: parent
            source: body.artwork
            asynchronous: true
            sourceSize: Qt.size(320, 320)
            fillMode: Image.PreserveAspectCrop
            visible: false
        }
        Rectangle { id: cutout; anchors.fill: parent; radius: cover.corner; visible: false; layer.enabled: true }
        MultiEffect {
            anchors.fill: parent
            visible: art.status === Image.Ready
            source: art
            maskEnabled: true
            maskSource: cutout
            maskThresholdMin: .5
            maskSpreadAtMin: 1
        }
    }
    component Press: NiraliaButton {
        id: press
        contentItem: NiraliaText { text: press.text; font: press.font; color: press.enabled ? Theme.ink : Theme.muted; horizontalAlignment: Text.AlignHCenter }
        font.pixelSize: body.px(20)
        padding: 5 * body.u
        horizontalPadding: 9 * body.u
    }
    component Controls: Row {
        spacing: 2 * body.u
        Press { text: "\u{f04ae}"; Accessible.name: "Previous track"; enabled: body.player?.canGoPrevious ?? false; onClicked: body.player.previous() }
        Press { text: WidgetPlayer.playing ? "\u{f03e4}" : "\u{f040a}"; Accessible.name: WidgetPlayer.playing ? "Pause" : "Play"; enabled: body.player?.canTogglePlaying ?? false; onClicked: body.player.togglePlaying() }
        Press { text: "\u{f04ad}"; Accessible.name: "Next track"; enabled: body.player?.canGoNext ?? false; onClicked: body.player.next() }
    }
    component Seek: Item {
        height: 14 * body.u
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Math.max(3, 5 * body.u)
            radius: height / 2
            color: Qt.alpha(Theme.line, .55)
            Rectangle { width: parent.width * body.playhead; height: parent.height; radius: parent.radius; color: Theme.accent }
        }
        MouseArea {
            anchors.fill: parent
            enabled: (body.player?.canSeek ?? false) && body.player.length > 0
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => { body.playhead = mouse.x / width; body.player.position = body.playhead * body.player.length; }
        }
    }
    component Title: NiraliaText {
        text: body.player ? WidgetPlayer.title || body.player.identity : "Nothing playing"
        elide: Text.ElideRight
        font.bold: true
        font.pixelSize: body.px(16)
    }
    component Artist: NiraliaText { text: WidgetPlayer.artist; elide: Text.ElideRight; color: Theme.muted; font.pixelSize: body.px(13) }

    Loader {
        anchors.fill: parent
        sourceComponent: body.look === "card" ? card : body.look === "cover" ? tall : vinyl
    }
    Component {
        id: card
        Item {
            Cover { id: art; anchors.verticalCenter: parent.verticalCenter; width: Math.min(parent.height, parent.width * .4); height: width; corner: 14 * body.u }
            Column {
                anchors { left: art.right; leftMargin: 14 * body.u; right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 3 * body.u
                Title { width: parent.width }
                Artist { width: parent.width }
                Seek { width: parent.width }
                Controls { anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
    Component {
        id: tall
        Item {
            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width, 196 * body.u)
                spacing: 4 * body.u
                Cover { width: Math.min(parent.width, 150 * body.u); height: width; corner: 16 * body.u; anchors.horizontalCenter: parent.horizontalCenter }
                Title { width: parent.width; horizontalAlignment: Text.AlignHCenter }
                Artist { width: parent.width; horizontalAlignment: Text.AlignHCenter }
                Seek { width: parent.width }
                Controls { anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
    Component {
        id: vinyl
        Item {
            Rectangle {
                id: disc
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height)
                height: width
                radius: width / 2
                color: Qt.darker(Theme.paper, 1.4)
                border.color: Theme.line
                border.width: Math.max(1, 2 * body.u)
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: disc.width * (.92 - index * .09)
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.color: Qt.alpha(Theme.line, .5)
                    }
                }
                Cover { id: label; anchors.centerIn: parent; width: disc.width * .56; height: width; corner: width / 2 }
                Rectangle { anchors.centerIn: parent; width: disc.width * .07; height: width; radius: width / 2; color: Theme.ink }
                // Twenty steps a second look smooth at this speed and cost a third of a full animation.
                Timer { interval: 50; repeat: true; running: WidgetPlayer.playing; onTriggered: label.rotation = (label.rotation + 2) % 360 }
                Rectangle {
                    anchors.centerIn: parent
                    width: disc.width * .34
                    height: width
                    radius: width / 2
                    color: Qt.alpha(Theme.paper, .75)
                    opacity: spin.containsMouse || !WidgetPlayer.playing ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.time(130) } }
                    NiraliaText { anchors.centerIn: parent; text: WidgetPlayer.playing ? "\u{f03e4}" : "\u{f040a}"; color: Theme.accent; font.pixelSize: body.px(34) }
                }
                MouseArea {
                    id: spin
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (body.player?.canTogglePlaying) body.player.togglePlaying()
                }
            }
        }
    }
}
