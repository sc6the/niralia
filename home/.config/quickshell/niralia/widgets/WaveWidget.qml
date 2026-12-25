pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import ".."

// Audio visualiser. Cava runs only while something plays and this widget is on screen.
WidgetBody {
    id: body
    property var levels: []
    property bool resting: true
    readonly property real peak: height - 8

    Process {
        running: WidgetPlayer.playing && Settings.get("widgets.visualiser") !== false
        command: ["cava", "-p", Quickshell.shellPath("widgets/cava.ini")]
        stdout: SplitParser {
            onRead: line => {
                const next = line.split(";", 30).map(value => Math.min(1, Number(value) / 1000));
                const quiet = next.every(value => value < .004);
                // Silence draws nothing after the first flat frame.
                if (quiet && body.resting)
                    return;
                body.resting = quiet;
                body.levels = next;
            }
        }
        onRunningChanged: if (!running) { body.levels = []; body.resting = true; }
    }

    // A smooth curve through the levels, from the outer edge towards the centre.
    readonly property var curve: {
        const count = levels.length, w = width * .425, points = [Qt.point(0, height + 6)];
        if (look !== "wave" || count < 2)
            return [];
        const at = i => levels[count - 1 - Math.max(0, Math.min(count - 1, i))];
        for (let i = 0; i < count - 1; i++) {
            const a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
            for (let s = 0; s < 4; s++) {
                const t = s / 4;
                const v = .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
                points.push(Qt.point((i + t) / (count - 1) * w, height + 6 - Math.max(0, v) * peak));
            }
        }
        points.push(Qt.point(w, height + 6 - at(count - 1) * peak), Qt.point(w, height + 6));
        return points;
    }

    clip: true
    Shape {
        anchors.fill: parent
        visible: body.curve.length > 0
        preferredRendererType: Shape.CurveRenderer
        component Side: ShapePath {
            fillColor: Qt.alpha(Theme.accent, .3)
            strokeColor: Qt.alpha(Theme.accent, .6)
            strokeWidth: 4
            joinStyle: ShapePath.RoundJoin
        }
        Side { PathPolyline { path: body.curve } }
        Side { PathPolyline { path: body.curve.map(point => Qt.point(body.width - point.x, point.y)) } }
    }
    Repeater {
        model: body.look === "bars" ? 60 : body.look === "compact" ? 24 : 0
        Rectangle {
            required property int index
            readonly property int count: body.look === "bars" ? 60 : 24
            readonly property real slot: body.width / count
            // Low notes sit in the middle.
            readonly property int band: Math.floor(Math.abs(index - (count - 1) / 2) * 30 / (count / 2))
            width: Math.max(2, slot * .55)
            height: Math.max(body.look === "compact" ? width : 0, (body.levels[band] ?? 0) * body.height)
            radius: width / 2
            x: slot * index + (slot - width) / 2
            y: body.look === "compact" ? (body.height - height) / 2 : body.height - height
            color: Qt.alpha(Theme.accent, body.look === "compact" ? .9 : .55)
        }
    }
}
