import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Where the windows of the workspace on screen are. Niri reports the sizes of tiled windows, but not how far
// they are scrolled. That is worked out the way niri does it, and corrected by niralia-view, which looks for
// the windows' edges on the screen. Scrolling with the touchpad cannot be noticed in any other way.
Scope {
    id: tracker
    property var windows: []
    property var workspace: null
    property string output: ""
    property real width: 0
    property real height: 0
    // The usable part of the screen starts below a bar at the top.
    property real top: 0
    property real gap: 0
    property bool active: true

    // The first column's left edge on the screen.
    property real start: gap
    // By workspace: the column that stays in place when others change, and where it is.
    property var anchors: ({})
    property int request: 0
    property string arrangement: ""

    readonly property var columns: {
        const found = {};
        for (const window of windows) {
            const place = window.layout?.pos_in_scrolling_layout;
            if (place)
                found[place[0]] = (found[place[0]] ?? []).concat({id: window.id, row: place[1], size: window.layout.tile_size});
        }
        let x = 0;
        return Object.keys(found).map(Number).sort((a, b) => a - b).map(key => {
            const tiles = found[key].sort((a, b) => a.row - b.row);
            const column = {x: x, width: Math.max(...tiles.map(tile => tile.size[0])), tiles: tiles};
            x += column.width + gap;
            return column;
        });
    }
    // [x, y, width, height] of every window.
    readonly property var areas: {
        const found = [];
        for (const window of windows) {
            const place = window.layout?.tile_pos_in_workspace_view, size = window.layout?.tile_size;
            if (!window.layout?.pos_in_scrolling_layout && place)
                found.push([place[0], place[1] - top, size[0], size[1]]);
        }
        for (const column of columns) {
            let y = gap;
            for (const tile of column.tiles) {
                // Fullscreen windows have no gap around them.
                found.push([start + column.x, tile.size[1] > height ? -top : y, column.width, tile.size[1]]);
                y += tile.size[1] + gap;
            }
        }
        return found;
    }

    onWindowsChanged: Qt.callLater(follow)
    onWorkspaceChanged: Qt.callLater(follow)
    onWidthChanged: Qt.callLater(follow)
    onHeightChanged: Qt.callLater(follow)
    onGapChanged: Qt.callLater(follow)
    onActiveChanged: Qt.callLater(follow)

    function follow(): void {
        if (!workspace || width <= 0)
            return;
        const holds = id => columns.find(column => column.tiles.some(tile => tile.id === id));
        const last = anchors[workspace.id], kept = holds(last?.id);
        let next = kept ? last.x - kept.x : last?.start ?? gap;
        // A focused floating window leaves the columns where they are.
        const focused = holds(workspace.active_window_id);
        const column = focused ?? kept ?? columns[0];
        if (column) {
            // As in niri: scroll no further than needed to show the focused column.
            const pad = Math.max(0, Math.min(gap, (width - column.width) / 2));
            const left = next + column.x, toLeft = pad - left, toRight = width - pad - column.width - left;
            if (column.width >= width)
                next = -column.x;
            else if (toLeft > 0 || toRight < 0)
                next += Math.abs(toLeft) <= Math.abs(toRight) ? toLeft : toRight;
        }
        settle(next, column);
        const wanted = JSON.stringify([active, workspace.id, workspace.active_window_id, output, width, height, top, gap, columns]);
        if (wanted !== arrangement) {
            arrangement = wanted;
            request++;
            look();
        }
    }
    function settle(position: real, column: var): void {
        start = position;
        anchors[workspace.id] = {id: column?.tiles[0].id ?? null, x: position + (column?.x ?? 0), start: position};
    }
    function look(): void {
        if (!eyes.running)
            return;
        const band = Math.min(240, height);
        eyes.write(JSON.stringify({
            id: request, output: output, width: width, y: Math.round(top + (height - band) / 2), height: band, gap: gap,
            columns: active ? columns.map(column => column.width) : [], guess: start
        }) + "\n");
    }

    Process {
        id: eyes
        command: [Theme.home + "/.local/bin/niralia-view"]
        running: true
        stdinEnabled: true
        onStarted: tracker.look()
        onExited: again.restart()
        stdout: SplitParser {
            onRead: line => {
                const [id, position] = line.split(" ").map(Number);
                if (id !== tracker.request || !tracker.active)
                    return;
                const active = tracker.workspace?.active_window_id;
                tracker.settle(position, tracker.columns.find(column => column.tiles.some(tile => tile.id === active)) ?? tracker.columns[0]);
            }
        }
    }
    Timer { id: again; interval: 30000; onTriggered: eyes.running = true }
}
