pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every setting of the shell. Only values that differ from defaults.json are saved,
// so new versions can bring better defaults without touching what was chosen.
Singleton {
    id: settings
    readonly property string home: Quickshell.env("HOME")
    readonly property string folder: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/niralia"
    // Read before anything else is built, so no part ever sees a missing value.
    readonly property var defaults: JSON.parse(standards.text())
    property var saved: ({})
    // What the niri configuration sets by itself, written by niralia-niri.
    property var niri: ({})
    readonly property var all: merge(defaults, saved)
    // Changes whenever the profile picture does.
    property int faceVersion: 0
    readonly property string account: Quickshell.env("USER") ?? ""
    FileView { path: settings.home + "/.face"; watchChanges: true; preload: false; printErrors: false; onFileChanged: settings.faceVersion++ }
    property string savedText: ""

    function plain(value: var): bool { return value !== null && typeof value === "object" && !Array.isArray(value); }
    function merge(base: var, changes: var): var {
        const result = Object.assign({}, base);
        for (const key in changes) {
            if (plain(base?.[key]) && plain(changes[key]))
                result[key] = merge(base[key], changes[key]);
            // A value of the wrong type would break bindings, so it falls back to the default.
            else if (base?.[key] === undefined || typeof base[key] === typeof changes[key] && Array.isArray(base[key]) === Array.isArray(changes[key]))
                result[key] = changes[key];
        }
        return result;
    }
    function walk(tree: var, path: string): var {
        return path.split(".").reduce((node, key) => node?.[key], tree);
    }
    function get(path: string): var { return walk(all, path); }
    function standard(path: string): var { return walk(defaults, path); }
    function changed(path: string): bool { return walk(saved, path) !== undefined; }

    function set(path: string, value: var): void {
        if (JSON.stringify(value) === JSON.stringify(standard(path)))
            return reset(path);
        const keys = path.split("."), next = JSON.parse(JSON.stringify(saved));
        let node = next;
        for (const key of keys.slice(0, -1))
            node = node[key] = plain(node[key]) ? node[key] : {};
        node[keys[keys.length - 1]] = value;
        saved = next;
        saving.restart();
    }
    function reset(path: string): void {
        const keys = path.split("."), next = JSON.parse(JSON.stringify(saved));
        const trail = [next];
        for (const key of keys.slice(0, -1)) {
            const node = trail[trail.length - 1][key];
            if (!plain(node))
                return;
            trail.push(node);
        }
        delete trail[trail.length - 1][keys[keys.length - 1]];
        for (let depth = trail.length - 1; depth > 0; depth--)
            if (Object.keys(trail[depth]).length === 0)
                delete trail[depth - 1][keys[depth - 1]];
        saved = next;
        saving.restart();
    }
    function resetAll(): void {
        saved = {};
        saving.restart();
    }

    // Commands from the settings run in a shell that also finds the desktop's own scripts.
    function run(command: string): void {
        Quickshell.execDetached(["sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\"; " + command]);
    }

    // Look values are shared by all parts. A part that stopped following has its own.
    // Values set in niri itself, for example with nirimod, replace the shared ones.
    function shared(key: string): var { return niri.overrides?.[key] ?? get("look." + key); }
    function follows(part: string): bool { return get("parts." + part + ".follow") !== false; }
    function part(name: string, key: string): var {
        return (follows(name) ? undefined : get("parts." + name + "." + key)) ?? shared(key);
    }
    function setFollow(name: string, follow: bool): void {
        if (!follow)
            for (const key of ["rounding", "opacity", "blur", "shadow"])
                if (get("parts." + name + "." + key) === undefined)
                    set("parts." + name + "." + key, shared(key));
        set("parts." + name + ".follow", follow);
    }

    function load(text: string): void {
        if (!text || text === savedText)
            return;
        try {
            const read = JSON.parse(text);
            saved = plain(read) ? read : {};
            savedText = text;
        } catch (error) {
            // Never overwrite a file with a typing mistake in it. The last good settings stay active.
            console.warn("Niralia settings: settings.json cannot be read:", error);
        }
    }

    FileView {
        id: standards
        path: Quickshell.shellPath("defaults.json")
        blockLoading: true
    }
    FileView {
        id: file
        path: settings.folder + "/settings.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: settings.load(text())
    }
    Component.onCompleted: {
        load(file.text());
        loadNiri(overrides.text());
        applied = external;
    }
    function loadNiri(text: string): void {
        if (!text)
            return;
        try { niri = JSON.parse(text); }
        catch (error) { console.warn("Niralia settings: niri-state.json cannot be read:", error); }
    }
    FileView {
        id: overrides
        path: settings.folder + "/niri-state.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: settings.loadNiri(text())
    }
    Timer {
        id: saving
        interval: 250
        onTriggered: {
            settings.savedText = JSON.stringify(settings.saved, null, 2) + "\n";
            file.setText(settings.savedText);
        }
    }

    // Terminals, launcher, lock screen, niri and the login screen read files, which are written again when these change.
    readonly property string external: JSON.stringify([all.look, all.parts, all.cursor, all.windows, all.login, all.profile, all.bar.floating, all.wallpaper.fitScreen, niri.overrides])
    property string applied: ""
    onExternalChanged: if (applied && external !== applied) applying.restart()
    Timer {
        id: applying
        interval: 500
        onTriggered: {
            if (renderer.running)
                return restart();
            settings.applied = settings.external;
            renderer.running = true;
        }
    }
    Process {
        id: renderer
        command: [settings.home + "/.local/bin/niralia-theme", "refresh"]
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Niralia theme:", text.trim()) }
    }
}
