pragma Singleton
import QtQuick
import Quickshell

// Timed lyrics from lrclib.net for the playing track, looked up only while a lyrics widget is visible.
Singleton {
    id: lyrics
    property int users: 0
    property var lines: []
    property bool loading: false
    property string loadedKey: ""
    readonly property string key: WidgetPlayer.title && WidgetPlayer.artist ? WidgetPlayer.artist + "\n" + WidgetPlayer.title : ""

    onKeyChanged: settle.restart()
    onUsersChanged: settle.restart()

    // Players send title and artist one after the other.
    Timer { id: settle; interval: 350; onTriggered: lyrics.load() }

    function parse(text: string): var {
        const found = [];
        for (const line of text.split("\n")) {
            const words = line.replace(/\[[^\]]*\]/g, "").trim();
            for (const stamp of line.match(/\[\d+:\d+(\.\d+)?\]/g) ?? []) {
                const [minutes, seconds] = stamp.slice(1, -1).split(":").map(Number);
                found.push({time: minutes * 60 + seconds, text: words});
            }
        }
        return found.sort((a, b) => a.time - b.time);
    }
    function load(): void {
        if (!users || key === loadedKey)
            return;
        const wanted = key, length = Math.round(WidgetPlayer.player?.length ?? 0);
        loadedKey = wanted;
        lines = [];
        if (!wanted)
            return;
        loading = true;
        const query = "artist_name=" + encodeURIComponent(WidgetPlayer.artist) + "&track_name=" + encodeURIComponent(WidgetPlayer.title);
        WidgetWeather.get("https://lrclib.net/api/search?" + query, results => {
            if (wanted !== loadedKey)
                return;
            loading = false;
            const timed = (results ?? []).filter(entry => entry.syncedLyrics);
            timed.sort((a, b) => Math.abs(a.duration - length) - Math.abs(b.duration - length));
            // Another version of the song would run out of step.
            if (timed.length && (!length || Math.abs(timed[0].duration - length) < 6))
                lines = parse(timed[0].syncedLyrics);
            if (!results)
                loadedKey = "";
        });
    }
}
