pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// The widget catalog, and the arrangement saved in niralia/widgets.json.
// Positions and sizes are counted in grid steps, so widgets line up with each other.
Singleton {
    id: store
    readonly property int step: 20
    property int columns: 95
    property int rows: 51
    property var widgets: []
    property bool ready: false
    property string savedText: ""
    readonly property var ids: widgets.map(widget => widget.id)

    readonly property var shapes: [
        {key: "synced", name: "Synced"}, {key: "rounded", name: "Rounded"}, {key: "soft", name: "Soft"}, {key: "pill", name: "Pill"},
        {key: "leaf", name: "Leaf"}, {key: "cookie", name: "Cookie"}, {key: "outline", name: "Outline"},
        {key: "shadow", name: "Drop shadow"}, {key: "bare", name: "None"}
    ]

    // Every look can bring its own size and shape. Options are shown in the editor.
    readonly property var catalog: [
        {type: "clock", name: "Clock", icon: "\u{f0150}", source: "ClockWidget.qml", options: [
            {key: "seconds", name: "Second hand", kind: "toggle", value: false, look: "analog"}], looks: [
            {key: "wide", name: "Wide", size: [30, 12], shape: "synced"},
            {key: "stacked", name: "Stacked", size: [11, 16], shape: "synced"},
            {key: "analog", name: "Analog", size: [12, 12], shape: "cookie"},
            {key: "small", name: "Small", size: [12, 6], shape: "pill"}]},
        {type: "lyrics", name: "Lyrics", icon: "\u{f036e}", source: "LyricsWidget.qml", looks: [
            {key: "lines", name: "Three lines", size: [15, 12], shape: "synced"},
            {key: "single", name: "One line", size: [30, 4], shape: "pill"}]},
        {type: "system", name: "System", icon: "\u{f035b}", source: "SystemWidget.qml", looks: [
            {key: "bars", name: "Bars", size: [15, 12], shape: "synced"},
            {key: "rings", name: "Rings", size: [18, 6], shape: "pill"},
            {key: "graph", name: "Graph", size: [18, 9], shape: "synced"}]},
        {type: "media", name: "Media", icon: "\u{f075a}", source: "MediaWidget.qml", looks: [
            {key: "card", name: "Card", size: [20, 8], shape: "synced"},
            {key: "cover", name: "Cover", size: [12, 17], shape: "synced"},
            {key: "vinyl", name: "Vinyl", size: [12, 12], shape: "bare"}]},
        {type: "wave", name: "Visualiser", icon: "\u{f147d}", source: "WaveWidget.qml", passive: true, looks: [
            {key: "wave", name: "Wave", size: [95, 19], shape: "bare"},
            {key: "bars", name: "Bars", size: [95, 12], shape: "bare"},
            {key: "compact", name: "Compact", size: [15, 5], shape: "pill"}]},
        {type: "weather", name: "Weather", icon: "\u{f0595}", source: "WeatherWidget.qml", options: [
            {key: "city", name: "City", kind: "text", value: ""}], looks: [
            {key: "now", name: "Now", size: [12, 6], shape: "pill"},
            {key: "days", name: "Forecast", size: [15, 12], shape: "synced"}]},
        {type: "calendar", name: "Calendar", icon: "\u{f0e17}", source: "CalendarWidget.qml", looks: [
            {key: "month", name: "Month", size: [15, 15], shape: "synced"},
            {key: "week", name: "Week", size: [20, 6], shape: "pill"},
            {key: "day", name: "Day", size: [9, 9], shape: "leaf"}]},
        {type: "todo", name: "To-do", icon: "\u{f0135}", source: "TodoWidget.qml", looks: [
            {key: "list", name: "List", size: [15, 14], shape: "synced"},
            {key: "progress", name: "Progress", size: [15, 14], shape: "synced"}]},
        {type: "note", name: "Note", icon: "\u{f039a}", source: "NoteWidget.qml", looks: [
            {key: "plain", name: "Plain", size: [12, 10], shape: "leaf"},
            {key: "large", name: "Large", size: [20, 6], shape: "bare"}]},
        {type: "timer", name: "Timer", icon: "\u{f051b}", source: "TimerWidget.qml", options: [
            {key: "minutes", name: "Minutes", kind: "number", value: 25, from: 1, to: 120}], looks: [
            {key: "ring", name: "Ring", size: [11, 11], shape: "cookie"},
            {key: "digits", name: "Digits", size: [15, 6], shape: "pill"}]},
        {type: "volume", name: "Volume", icon: "\u{f057e}", source: "VolumeWidget.qml", options: [
            {key: "microphone", name: "Microphone", kind: "toggle", value: false}], looks: [
            {key: "slider", name: "Slider", size: [15, 4], shape: "pill"},
            {key: "dial", name: "Dial", size: [9, 9], shape: "cookie"},
            {key: "column", name: "Column", size: [4, 12], shape: "pill"}]},
        {type: "button", name: "Shortcut", icon: "\u{f14de}", source: "ButtonWidget.qml", options: [
            {key: "icon", name: "Icon", kind: "text", value: "\u{f0256}"},
            {key: "label", name: "Label", kind: "text", value: "Files"},
            {key: "command", name: "Command", kind: "text", value: "thunar"}], looks: [
            {key: "icon", name: "Icon", size: [5, 5], shape: "synced"},
            {key: "label", name: "Label", size: [9, 4], shape: "pill"}]},
        {type: "mascot", name: "Mascot", icon: "\u{f03e9}", source: "MascotWidget.qml", options: [
            {key: "bubble", name: "Say notifications", kind: "toggle", value: false},
            {key: "onTop", name: "Stay on top of windows", kind: "toggle", value: false},
            {key: "topic", name: "Say when clicked", kind: "choice", value: "time", choices: [
                ["weather", "Weather"], ["ram", "RAM"], ["gpu", "GPU"], ["cpu", "CPU"], ["time", "Time"], ["song", "Current song"], ["none", "Nothing"]]},
            {key: "city", name: "City", kind: "text", value: "", when: ["topic", "weather"]}], looks: [
            {key: "pet", name: "Pet", size: [12, 12], shape: "bare"},
            {key: "framed", name: "Framed", size: [14, 14], shape: "cookie"}]},
        {type: "battery", name: "Battery", icon: "\u{f0079}", source: "BatteryWidget.qml", looks: [
            {key: "ring", name: "Ring", size: [8, 8], shape: "cookie"},
            {key: "bar", name: "Bar", size: [12, 4], shape: "pill"}]},
        {type: "picture", name: "Picture & GIF", icon: "\u{f02e9}", source: "PictureWidget.qml", options: [
            {key: "path", name: "File", kind: "file", value: ""},
            {key: "strength", name: "Opacity %", kind: "number", value: 100, from: 10, to: 100},
            {key: "speed", name: "Animation speed %", kind: "number", value: 100, from: 25, to: 300},
            {key: "mirror", name: "Mirror", kind: "toggle", value: false},
            {key: "sharp", name: "Sharp pixels", kind: "toggle", value: false}], looks: [
            {key: "free", name: "Whole picture", size: [14, 14], shape: "bare"},
            {key: "square", name: "Rounded", size: [14, 14], shape: "bare"},
            {key: "round", name: "Round", size: [12, 12], shape: "bare"}]}
    ]

    // The arrangement of the Caelestia desktop. Sizes past the edge are cut to the screen.
    readonly property var standard: [
        {id: "wave", type: "wave", look: "wave", shape: "bare", x: 0, y: 999, w: 999, h: 19},
        {id: "clock", type: "clock", look: "wide", shape: "synced", x: 0, y: 0, w: 30, h: 12},
        {id: "lyrics", type: "lyrics", look: "lines", shape: "synced", x: 0, y: 12, w: 15, h: 12},
        {id: "system", type: "system", look: "bars", shape: "synced", x: 15, y: 12, w: 15, h: 12}
    ]

    function info(type: string): var { return catalog.find(entry => entry.type === type) ?? null; }
    function find(id: string): var { return widgets.find(widget => widget.id === id) ?? null; }
    function look(widget: var): var {
        const looks = info(widget?.type ?? "")?.looks ?? [];
        return looks.find(entry => entry.key === widget.look) ?? looks[0] ?? null;
    }
    // Saved in grid steps, and kept on screens smaller than the one they were arranged on.
    function cells(widget: var): var {
        const w = Math.min(widget?.w ?? 1, columns), h = Math.min(widget?.h ?? 1, rows);
        return {x: Math.max(0, Math.min(columns - w, widget?.x ?? 0)), y: Math.max(0, Math.min(rows - h, widget?.y ?? 0)), w: w, h: h};
    }
    function staysOnTop(widget: var): bool { return widget?.type === "mascot" && !!option(widget, "onTop"); }
    function option(widget: var, key: string): var {
        return widget?.config?.[key] ?? info(widget?.type ?? "")?.options?.find(entry => entry.key === key)?.value;
    }

    function change(id: string, values: var): void {
        widgets = widgets.map(widget => widget.id === id ? Object.assign({}, widget, values) : widget);
        saving.restart();
    }
    function configure(id: string, key: string, value: var): void {
        const widget = find(id);
        if (widget)
            change(id, {config: Object.assign({}, widget.config ?? {}, {[key]: value})});
    }
    function setLook(id: string, key: string): void {
        const chosen = info(find(id)?.type ?? "")?.looks.find(entry => entry.key === key);
        if (chosen)
            change(id, {look: key, shape: chosen.shape, w: chosen.size[0], h: chosen.size[1]});
    }
    function freeSpot(w: int, h: int): var {
        const taken = widgets.filter(widget => !info(widget.type)?.passive);
        for (let y = 0; y + h <= rows; y++)
            for (let x = 0; x + w <= columns; x++)
                if (!taken.some(other => x < other.x + other.w && other.x < x + w && y < other.y + other.h && other.y < y + h))
                    return {x: x, y: y};
        return {x: Math.max(0, Math.round((columns - w) / 2)), y: Math.max(0, Math.round((rows - h) / 2))};
    }
    function newId(type: string): string { return type + "-" + Date.now().toString(36); }
    function add(type: string): string {
        const first = info(type)?.looks[0];
        if (!first)
            return "";
        const id = newId(type);
        const spot = info(type).passive ? {x: 0, y: 999} : freeSpot(first.size[0], first.size[1]);
        const widget = {id: id, type: type, look: first.key, shape: first.shape, x: spot.x, y: spot.y, w: first.size[0], h: first.size[1]};
        // Passive widgets go underneath, where they cannot cover anything clickable.
        widgets = info(type).passive ? [widget].concat(widgets) : widgets.concat(widget);
        saving.restart();
        return id;
    }
    function duplicate(id: string): string {
        const original = find(id);
        if (!original)
            return "";
        const copy = Object.assign({}, original, freeSpot(original.w, original.h), {id: newId(original.type)});
        widgets = widgets.concat(copy);
        saving.restart();
        return copy.id;
    }
    function remove(id: string): void {
        widgets = widgets.filter(widget => widget.id !== id);
        saving.restart();
    }
    function restack(id: string, front: bool): void {
        const widget = find(id), others = widgets.filter(other => other.id !== id);
        widgets = front ? others.concat(widget) : [widget].concat(others);
        saving.restart();
    }
    function reset(): void {
        widgets = standard;
        saving.restart();
    }

    function load(text: string): void {
        if (text === savedText && ready)
            return;
        try {
            const seen = {};
            widgets = (JSON.parse(text).widgets ?? standard).filter(widget => {
                const valid = info(widget.type) && widget.id && !seen[widget.id]
                    && [widget.x, widget.y, widget.w, widget.h].every(Number.isFinite);
                seen[widget.id] = true;
                return valid;
            });
            savedText = text;
        } catch (error) {
            console.warn("Niralia widgets: widgets.json cannot be read:", error);
            if (!ready) widgets = standard;
        }
        ready = true;
    }

    Timer {
        id: saving
        interval: 400
        onTriggered: {
            store.savedText = JSON.stringify({version: 1, widgets: store.widgets}, null, 2) + "\n";
            file.setText(store.savedText);
        }
    }
    FileView {
        id: file
        path: Theme.config + "/niralia/widgets.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: store.load(text())
        onLoadFailed: if (!store.ready) { store.widgets = store.standard; store.ready = true; }
    }

    // Timers ring from here, because the widget itself is unloaded while a window covers it.
    readonly property real nextRing: widgets.reduce((soonest, widget) => {
        const ends = widget.type === "timer" ? widget.config?.ends ?? 0 : 0;
        return ends && (!soonest || ends < soonest) ? ends : soonest;
    }, 0)
    onNextRingChanged: arm()
    function arm(): void {
        ring.stop();
        if (nextRing) {
            ring.interval = Math.max(1, Math.min(60000, nextRing - Date.now()));
            ring.start();
        }
    }
    Timer {
        id: ring
        onTriggered: {
            const now = Date.now();
            for (const widget of store.widgets) {
                if (widget.type === "timer" && widget.config?.ends && widget.config.ends <= now + 20) {
                    store.change(widget.id, {config: Object.assign({}, widget.config, {ends: 0, left: 0})});
                    // Old timers that ended while the shell was not running stay quiet.
                    if (now - widget.config.ends < 60000)
                        Quickshell.execDetached(["notify-send", "-a", "Timer", "Time is up", `${store.option(widget, "minutes")} minutes are over.`]);
                }
            }
            store.arm();
        }
    }
}
