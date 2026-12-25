import QtQuick
import ".."

WidgetBody {
    id: body
    property int current: -1
    readonly property var lines: WidgetLyrics.lines
    readonly property string words: lines[current]?.text || (lines.length ? "♪" : "")
    readonly property string idle: !WidgetPlayer.player ? "Nothing playing" : WidgetLyrics.loading ? "Looking for lyrics…"
                                   : lines.length ? "" : "No lyrics for this track"
    designWidth: look === "single" ? 520 : 252
    designHeight: look === "single" ? 50 : 190

    Component.onCompleted: WidgetLyrics.users++
    Component.onDestruction: WidgetLyrics.users--

    // Sleeps until the next line is due. Checking once a second also catches seeking.
    function follow(): void {
        const position = WidgetPlayer.player?.position ?? 0;
        let index = -1;
        while (index + 1 < lines.length && lines[index + 1].time <= position + .1)
            index++;
        current = index;
        const wait = lines[index + 1] ? (lines[index + 1].time - position) * 1000 : 1000;
        next.interval = Math.max(60, Math.min(1000, wait));
        if (WidgetPlayer.playing && lines.length)
            next.restart();
    }
    onLinesChanged: follow()
    Connections {
        target: WidgetPlayer
        function onPlayingChanged() { body.follow(); }
    }
    Timer { id: next; onTriggered: body.follow() }

    NiraliaText {
        anchors.centerIn: parent
        width: parent.width
        visible: !!body.idle
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: body.idle
        color: Theme.muted
        font.pixelSize: body.px(15)
    }
    Column {
        visible: !body.idle
        anchors.centerIn: parent
        width: parent.width
        spacing: 12 * body.u
        component Line: NiraliaText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            elide: Text.ElideRight
        }
        Line {
            visible: body.look !== "single"
            text: body.lines[body.current - 1]?.text ?? ""
            color: Theme.muted
            opacity: .7
            maximumLineCount: 2
            font.pixelSize: body.px(13)
        }
        Line {
            id: middle
            text: body.words
            color: Theme.accent
            maximumLineCount: body.look === "single" ? 1 : 3
            font.bold: true
            font.pixelSize: body.px(19)
            onTextChanged: arrive.restart()
            NumberAnimation { id: arrive; target: middle; property: "opacity"; from: .2; to: 1; duration: Theme.time(220) }
        }
        Line {
            visible: body.look !== "single"
            text: body.lines[body.current + 1]?.text ?? ""
            color: Theme.muted
            opacity: .7
            maximumLineCount: 2
            font.pixelSize: body.px(13)
        }
    }
}
