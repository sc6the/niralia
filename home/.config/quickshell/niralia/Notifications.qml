pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The notification service. Popups and the history are plain records, so both outlive
// the program that sent them. `live` holds the ones that can still be answered.
Singleton {
    id: root
    // Newest first: {key, app, icon, image, summary, body, critical, time, actions}
    property var history: []
    property var popups: []
    property var live: ({})
    // A mascot says them, so the usual popups stay away.
    property bool spoken: false
    readonly property int count: history.length
    readonly property bool silent: Settings.get("notifications.dnd") === true
    readonly property var apps: [...new Set(history.map(entry => entry.app).concat(Settings.get("notifications.muted") ?? []))].filter(Boolean).sort()
    property int nextKey: Date.now() % 1e9
    readonly property string file: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/niralia/notifications.json"

    function record(note: Notification, key: int): var {
        const image = String(note.image || "");
        return {
            key: key,
            app: note.appName || note.desktopEntry || "",
            icon: String(note.appIcon || DesktopEntries.heuristicLookup(note.desktopEntry || note.appName)?.icon || ""),
            image: image,
            summary: note.summary || note.appName || "Notification",
            // Remote pictures in a message would tell the sender that it was read.
            body: (note.body || "").replace(/<img[^>]*>/gi, ""),
            critical: note.urgency === NotificationUrgency.Critical,
            time: Date.now(),
            actions: [...note.actions].map(action => ({id: action.identifier, text: action.text}))
        };
    }
    function store(entry: var, transient: bool): void {
        const rest = history.filter(other => other.key !== entry.key);
        history = transient ? rest : [entry].concat(rest).slice(0, Settings.get("notifications.history") ?? 30);
        saving.restart();
    }
    function show(entry: var, note: Notification): void {
        const muted = (Settings.get("notifications.muted") ?? []).includes(entry.app);
        if (muted || silent && !entry.critical)
            return;
        // -1 leaves the time to the shell and 0 means that it stays.
        const wanted = note.expireTimeout;
        const time = entry.critical || wanted === 0 ? 0 : wanted > 0 ? wanted : (Settings.get("notifications.timeout") ?? 5) * 1000;
        const popup = Object.assign({duration: time}, entry);
        const shown = popups.some(other => other.key === entry.key);
        popups = shown ? popups.map(other => other.key === entry.key ? popup : other)
                       : [popup].concat(popups).slice(0, Settings.get("notifications.visible") ?? 4);
    }
    function receive(note: Notification, key: int): void {
        const entry = record(note, key);
        store(entry, note.transient);
        show(entry, note);
    }

    function hide(key: int): void { popups = popups.filter(entry => entry.key !== key); }
    function release(key: int, dismissed: bool): void {
        const note = live[key];
        if (!note)
            return;
        const next = Object.assign({}, live);
        delete next[key];
        live = next;
        if (dismissed) note.dismiss();
        else note.expire();
    }
    function remove(key: int): void {
        hide(key);
        history = history.filter(entry => entry.key !== key);
        saving.restart();
        release(key, true);
    }
    function clear(): void {
        popups = [];
        history = [];
        saving.restart();
        for (const key of Object.keys(live))
            release(Number(key), true);
    }
    function invoke(key: int, id: string): void {
        const note = live[key];
        const action = note ? [...note.actions].find(action => action.identifier === id) : null;
        if (!action)
            return;
        action.invoke();
        if (!note.resident)
            remove(key);
    }
    function toggleSilent(): void { Settings.set("notifications.dnd", !silent); }
    onSilentChanged: if (silent) popups = popups.filter(entry => entry.critical)

    function ago(time: real, now: real): string {
        const minutes = Math.floor((now - time) / 60000);
        return minutes < 1 ? "now" : minutes < 60 ? minutes + "m" : minutes < 1440 ? Math.floor(minutes / 60) + "h" : Math.floor(minutes / 1440) + "d";
    }
    function plain(text: string): string {
        return text.replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
                   .replace(/&quot;/g, "\"").replace(/&(apos|#39);/g, "'").replace(/&amp;/g, "&");
    }
    function picture(entry: var): string {
        const name = entry?.image || entry?.icon || "";
        return !name ? "" : /^(file|image|data|qrc):/.test(name) ? name : name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true);
    }

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: note => {
            note.tracked = true;
            const key = root.nextKey++;
            root.live = Object.assign({}, root.live, {[key]: note});
            root.receive(note, key);
            watcher.createObject(root, {note: note, key: key});
        }
    }
    // A program can change a notification that is already shown, or take it back.
    Component {
        id: watcher
        Connections {
            id: watch
            required property Notification note
            required property int key
            target: note
            function changed(): void { Qt.callLater(root.updated, note, key); }
            function onSummaryChanged() { changed(); }
            function onBodyChanged() { changed(); }
            function onImageChanged() { changed(); }
            function onActionsChanged() { changed(); }
            function onClosed() {
                root.hide(key);
                if (root.live[key]) {
                    const next = Object.assign({}, root.live);
                    delete next[key];
                    root.live = next;
                }
                watch.destroy();
            }
        }
    }
    function updated(note: Notification, key: int): void {
        if (live[key] === note)
            receive(note, key);
    }

    // Only one program can receive notifications. mako may have been started by an earlier message.
    Process { command: ["pkill", "-u", Quickshell.env("USER"), "-x", "mako"]; running: true }
    Process { id: folder; command: ["mkdir", "-p", "-m", "700", root.file.replace(/\/[^/]*$/, "")]; running: true }
    FileView {
        id: saved
        path: root.file
        printErrors: false
        blockLoading: true
        onLoaded: {
            try {
                const read = JSON.parse(text());
                if (Array.isArray(read))
                    root.history = read.filter(entry => entry?.key && entry.summary).map(entry => Object.assign(entry, {actions: []}));
            } catch (error) { console.warn("Niralia notifications:", error); }
        }
    }
    Timer {
        id: saving
        interval: 400
        // Pictures sent as raw data only exist while the shell runs.
        onTriggered: saved.setText(JSON.stringify(root.history.map(entry =>
            Object.assign({}, entry, {actions: [], image: entry.image.startsWith("image:") ? "" : entry.image}))))
    }
}
