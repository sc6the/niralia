pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io

// The playing song. It takes the place of everything in the middle of the bar.
NiraliaButton {
    id: island
    required property var player
    required property int outputId
    required property real maximumWidth
    readonly property real restingWidth: 100
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string track: player?.trackTitle || player?.identity || "Playing"
    readonly property url artwork: player?.trackArtUrl ?? ""
    readonly property var silent: [0, 0, 0, 0, 0, 0]
    property var levels: silent
    property string displayedTrack: ""
    property url displayedArtwork: ""
    // Off while the bar is edited.
    property bool allowed: true
    property real playbackMix: playing && allowed ? 1 : 0
    visible: playbackMix > 0
    enabled: playing && allowed
    property real mediaWidth: Math.max(restingWidth, Math.min(maximumWidth, Math.max(180, title.implicitWidth + 90)))
    Accessible.name: playing ? "Now playing: " + track + ". Open command dock" : "Command dock"
    implicitHeight: 33
    implicitWidth: restingWidth + (mediaWidth - restingWidth) * playbackMix
    padding: 4
    horizontalPadding: 9

    Behavior on playbackMix { NumberAnimation { duration: Theme.time(270); easing.type: Easing.InOutCubic } }
    Behavior on mediaWidth {
        enabled: island.playbackMix > 0.95
        NumberAnimation { duration: Theme.time(220); easing.type: Easing.OutCubic }
    }

    function rememberMedia(): void {
        if (playing) {
            displayedTrack = track;
            displayedArtwork = artwork;
        }
    }

    onPlayingChanged: {
        reconnect.stop();
        spectrum.running = playing;
        if (playing)
            rememberMedia();
        else
            levels = silent;
    }

    onTrackChanged: rememberMedia()
    onArtworkChanged: rememberMedia()
    Component.onCompleted: rememberMedia()

    onOutputIdChanged: {
        if (playing) {
            spectrum.running = false;
            reconnect.restart();
        }
    }

    Timer {
        id: reconnect
        interval: 950
        onTriggered: spectrum.running = island.playing
    }

    Process {
        id: spectrum
        command: [Theme.home + "/.local/bin/niralia-spectrum"]
        Component.onCompleted: running = island.playing
        stdout: SplitParser {
            onRead: line => {
                if (island.playing)
                    island.levels = line.split(" ").map(Number);
            }
        }
        onExited: {
            island.levels = island.silent;
            if (island.playing)
                reconnect.restart();
        }
    }

    background: null

    contentItem: Item {
        clip: true

        Rectangle {
            id: titleMask
            width: viewport.width
            height: viewport.height
            visible: false
            layer.enabled: viewport.overflow
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: titleRun.x < -1 ? "transparent" : "white" }
                GradientStop { position: Math.min(0.25, 8 / Math.max(1, titleMask.width)); color: "white" }
                GradientStop { position: Math.max(0.75, 1 - 11 / Math.max(1, titleMask.width)); color: "white" }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        RowLayout {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 4 * (1 - island.playbackMix)
            width: Math.max(0, island.mediaWidth - island.leftPadding - island.rightPadding)
            height: parent.height
            spacing: 7
            opacity: Math.max(0, (island.playbackMix - 0.33) / 0.67)

            Item {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                clip: true

                NiraliaText {
                    anchors.centerIn: parent
                    text: "󰎈"
                    font.pixelSize: 16
                    color: Theme.accent
                }
                Image {
                    anchors.fill: parent
                    source: island.displayedArtwork
                    sourceSize: Qt.size(48, 48)
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                }
            }

            Item {
                id: viewport
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                readonly property bool overflow: title.implicitWidth > width
                layer.enabled: overflow
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: titleMask
                }

                Row {
                    id: titleRun
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 24
                    NiraliaText {
                        id: title
                        text: island.displayedTrack
                        color: island.visualFocus ? Theme.accent : Theme.ink
                        font.bold: true

                        Behavior on text {
                            enabled: island.playbackMix > 0.97
                            SequentialAnimation {
                                id: titleSwap
                                NumberAnimation { target: titleRun; property: "opacity"; to: 0; duration: Theme.time(75) }
                                PropertyAction {}
                                NumberAnimation { target: titleRun; property: "opacity"; to: 1; duration: Theme.time(155) }
                            }
                        }
                    }
                    NiraliaText {
                        visible: viewport.overflow
                        text: title.text
                        font: title.font
                        color: title.color
                    }
                }

                SequentialAnimation {
                    running: island.playbackMix > 0.97 && viewport.overflow && viewport.width > 0 && !titleSwap.running
                    loops: Animation.Infinite
                    onStopped: titleRun.x = 0
                    PauseAnimation { duration: 1100 }
                    NumberAnimation {
                        target: titleRun
                        property: "x"
                        from: 0
                        to: -(title.implicitWidth + titleRun.spacing)
                        duration: Math.max(1000, Math.round((title.implicitWidth + titleRun.spacing) * 23))
                    }
                    PropertyAction { target: titleRun; property: "x"; value: 0 }
                }
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: 18
                spacing: 2
                Repeater {
                    model: island.silent.length
                    Rectangle {
                        required property int index
                        anchors.bottom: parent.bottom
                        width: 4
                        height: 2 + 2 * Math.round(8 * (island.levels[index] || 0))
                        radius: 1
                        color: index < 3 ? Theme.accent : Theme.second
                        Behavior on height { NumberAnimation { duration: Theme.time(95); easing.type: Easing.OutQuad } }
                    }
                }
            }
        }
    }
}
