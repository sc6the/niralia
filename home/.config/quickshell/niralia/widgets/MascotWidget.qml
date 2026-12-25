import QtQuick
import Quickshell.Io
import ".."

// The pixel mascot of the terminal greeting, in the wallpaper's colours. Click to pet it and to hear what it has to tell.
WidgetBody {
    id: body
    readonly property string mascotId: frame?.host.mascotId ?? ""
    property var pixels: ({})
    property var story: []
    property int index: 0
    readonly property var rows: story[index]?.rows ?? []
    readonly property int columns: rows[0]?.length ?? 23
    designWidth: 230
    designHeight: 230

    // The drawings live in niralia-fetch, so the terminal and this widget always match.
    onMascotIdChanged: if (mascotId) reader.exec([Theme.home + "/.local/bin/niralia-fetch", "--frames", "--mascot", mascotId])
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const drawing = JSON.parse(text);
                    body.index = 0;
                    body.pixels = drawing.pixels;
                    body.story = drawing.frames;
                } catch (error) {
                    console.warn("Niralia mascot widget:", error);
                }
            }
        }
    }
    Timer {
        running: body.story.length > 0
        repeat: true
        interval: (body.story[body.index]?.seconds ?? 1) * 1000
        onTriggered: body.index = (body.index + 1) % body.story.length
    }

    readonly property var inks: {
        const mixed = {};
        for (const letter in pixels) {
            const [first, second, amount] = pixels[letter], a = Theme[first], b = Theme[second];
            mixed[letter] = String(Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1));
        }
        return mixed;
    }
    onRowsChanged: art.requestPaint()
    onInksChanged: art.requestPaint()

    Canvas {
        id: art
        readonly property int cell: Math.max(1, Math.floor(Math.min(body.width / body.columns, body.height / Math.max(1, body.rows.length || 22))))
        property real hop: 0
        width: cell * body.columns
        height: cell * (body.rows.length || 22)
        x: Math.round((body.width - width) / 2)
        y: Math.round((body.height - height) / 2 - hop)
        onPaint: {
            const context = getContext("2d");
            context.clearRect(0, 0, width, height);
            body.rows.forEach((row, y) => {
                for (let x = 0; x < row.length; x++) {
                    // Runs of one colour are drawn as a single bar.
                    let end = x;
                    while (end + 1 < row.length && row[end + 1] === row[x])
                        end++;
                    if (row[x] !== ".") {
                        context.fillStyle = body.inks[row[x]] ?? "transparent";
                        context.fillRect(x * cell, y * cell, (end - x + 1) * cell, cell);
                    }
                    x = end;
                }
            });
        }
        SequentialAnimation {
            id: jump
            loops: 2
            NumberAnimation { target: art; property: "hop"; to: art.cell * 2; duration: Theme.time(110); easing.type: Easing.OutQuad }
            NumberAnimation { target: art; property: "hop"; to: 0; duration: Theme.time(130); easing.type: Easing.InQuad }
        }
    }
    Column {
        id: heart
        x: (body.width - width) / 2
        opacity: 0
        Repeater {
            model: [".v.v.", "vvvvv", ".vvv.", "..v.."]
            Row {
                required property string modelData
                Repeater {
                    model: parent.modelData.split("")
                    Rectangle { required property string modelData; width: art.cell; height: width; color: modelData === "v" ? Theme.second : "transparent" }
                }
            }
        }
        ParallelAnimation {
            id: love
            NumberAnimation { target: heart; property: "y"; from: body.height * .25; to: 0; duration: Theme.time(800); easing.type: Easing.OutCubic }
            SequentialAnimation {
                NumberAnimation { target: heart; property: "opacity"; from: 0; to: 1; duration: Theme.time(120) }
                NumberAnimation { target: heart; property: "opacity"; to: 0; duration: Theme.time(680) }
            }
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { love.restart(); jump.restart(); body.frame.host.tell(body.frame.widgetId); } }
}
