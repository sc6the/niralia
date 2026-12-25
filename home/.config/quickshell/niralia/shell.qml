//@ pragma UseQApplication
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "widgets"
import "settings"

ShellRoot {
    id: shell
    property var workspaces: []
    property var windows: ({})
    property var focusedWindow: null
    property string focusedOutput: ""
    property var telemetry: ({})
    property string menu: ""
    property var primaryWallpaper: null
    // Workspaces showing the desktop: the wallpaper is raised over their windows, which stay where they are.
    property var clearedWorkspaces: []
    property bool overviewOpen: false
    property bool editingWidgets: false
    readonly property var bar: barLoader.item
    readonly property var mainScreen: Quickshell.screens[0] ?? null

    function toggle(name: string): void { menu = menu === name ? "" : name; }
    function toggleDesktop(): void {
        const output = workspaces.find(ws => ws.is_focused)?.output ?? focusedOutput;
        const workspace = workspaces.find(ws => ws.is_active && ws.output === output);
        if (!workspace)
            return;
        if (clearedWorkspaces.includes(workspace.id))
            restoreDesktop(workspace.id);
        else if (Object.values(windows).some(w => w.workspace_id === workspace.id))
            clearedWorkspaces = clearedWorkspaces.concat(workspace.id);
    }
    function editWidgets(on: bool): void {
        menu = "";
        editingWidgets = on;
    }
    function restoreDesktop(id: int): void {
        if (clearedWorkspaces.includes(id))
            clearedWorkspaces = clearedWorkspaces.filter(cleared => cleared !== id);
    }

    IpcHandler {
        target: "niralia"
        function wallpapers(): void { shell.toggle("gallery"); }
        function controls(): void { shell.toggle("controls"); }
        function desktop(): void { shell.toggleDesktop(); }
        function widgets(): void { shell.editWidgets(!shell.editingWidgets); }
        function bar(): void { barLoader.item?.editing ? barLoader.item.finishEditing() : barLoader.item?.startEditing(); }
        function network(): void { shell.toggle("wifi"); }
        function settings(page: string): void {
            shell.menu = "";
            settingsWindow.active = true;
            settingsWindow.item.show(page);
        }
        function dnd(): void { Notifications.toggleSilent(); }
        function dock(): void { barLoader.item?.toggleDock(); }
        function refresh(): void { Theme.refresh(); }
        function close(): void { shell.menu = ""; }
        function state(): string {
            return JSON.stringify({menu: shell.menu, wallpaper: Theme.palette.source,
                                   accent: String(Theme.accent), active: shell.focusedWindow,
                                   motion: shell.primaryWallpaper?.motionStatus ?? "",
                                   motionPosition: shell.primaryWallpaper?.motionPosition ?? 0});
        }
    }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Process {
        id: events
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        onExited: reconnect.restart()
        stdout: SplitParser {
            onRead: line => {
                let event;
                try { event = JSON.parse(line); } catch (error) { return; }
                if (event.WorkspacesChanged) {
                    shell.workspaces = event.WorkspacesChanged.workspaces;
                    shell.focusedOutput = shell.workspaces.find(ws => ws.is_focused)?.output ?? "";
                    shell.clearedWorkspaces = shell.clearedWorkspaces.filter(id => shell.workspaces.some(ws => ws.id === id));
                } else if (event.WorkspaceActiveWindowChanged) {
                    // Opening, closing or switching to a window brings them all back.
                    const change = event.WorkspaceActiveWindowChanged;
                    shell.workspaces = shell.workspaces.map(ws => ws.id === change.workspace_id
                        ? Object.assign({}, ws, {active_window_id: change.active_window_id}) : ws);
                    shell.restoreDesktop(change.workspace_id);
                } else if (event.OverviewOpenedOrClosed) {
                    shell.overviewOpen = event.OverviewOpenedOrClosed.is_open;
                } else if (event.WorkspaceActivated) {
                    const activated = event.WorkspaceActivated;
                    const target = shell.workspaces.find(ws => ws.id === activated.id);
                    if (target) {
                        if (activated.focused)
                            shell.focusedOutput = target.output ?? "";
                        shell.workspaces = shell.workspaces.map(ws => ws.output === target.output
                            ? Object.assign({}, ws, {is_active: ws.id === target.id}) : ws);
                    }
                } else if (event.ConfigLoaded) {
                    // Someone, perhaps nirimod, changed the niri files. The shell follows their values.
                    if (!event.ConfigLoaded.failed) niriState.running = true;
                } else if (event.WindowsChanged) {
                    shell.windows = event.WindowsChanged.windows.reduce((records, w) => { records[w.id] = w; return records; }, {});
                    shell.focusedWindow = (event.WindowsChanged.windows.find(w => w.is_focused) ?? {}).id ?? null;
                } else if (event.WindowOpenedOrChanged) {
                    const w = event.WindowOpenedOrChanged.window;
                    shell.windows = Object.assign({}, shell.windows, {[w.id]: w});
                    if (w.is_focused)
                        shell.focusedWindow = w.id;
                } else if (event.WindowLayoutsChanged) {
                    const resized = Object.assign({}, shell.windows);
                    for (const [id, layout] of event.WindowLayoutsChanged.changes)
                        if (resized[id])
                            resized[id] = Object.assign({}, resized[id], {layout: layout});
                    shell.windows = resized;
                } else if (event.WindowFocusChanged) {
                    shell.focusedWindow = event.WindowFocusChanged.id;
                    if (shell.focusedWindow !== null && ["wifi", "battery", "tray"].includes(shell.menu))
                        shell.menu = "";
                } else if (event.WindowClosed) {
                    const records = Object.assign({}, shell.windows);
                    delete records[event.WindowClosed.id];
                    shell.windows = records;
                }
            }
        }
    }
    Timer { id: reconnect; interval: 1800; onTriggered: events.running = true }

    Process { id: niriState; command: [Theme.home + "/.local/bin/niralia-niri", "status"] }

    Process {
        id: status
        command: [Theme.cli, "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { shell.telemetry = JSON.parse(text); }
                catch (error) { console.warn("Niralia status:", error); }
            }
        }
    }
    Timer { interval: 4500; repeat: true; running: true; onTriggered: status.running = true }

    Variants {
        model: Quickshell.screens
        delegate: WallpaperSurface {
            id: wallpaperSurface
            readonly property var workspace: shell.workspaces.find(ws => ws.is_active && ws.output === screen?.name) ?? null
            readonly property var activeSize: shell.windows[workspace?.active_window_id]?.layout?.window_size ?? [0, 0]
            readonly property var activeLayout: shell.windows[workspace?.active_window_id]?.layout ?? null
            readonly property bool isMain: screen === shell.mainScreen
            overview: shell.overviewOpen
            raised: !shell.overviewOpen && shell.clearedWorkspaces.includes(workspace?.id) || isMain && shell.editingWidgets && !widgetLayer.picking
            // The widgets take the keyboard instead when they are on this screen.
            takesKeyboard: !(isMain && widgetLayer.visible)
            // Fullscreen windows are drawn over the bar's layer.
            overFullscreen: activeSize[0] >= screen?.width && activeSize[1] >= screen?.height
            overMaximized: !!activeLayout?.pos_in_scrolling_layout && activeLayout.tile_size[0] >= screen?.width - 2 * Settings.shared("gaps") - 1
            function syncPrimary(): void {
                if (screen === shell.mainScreen)
                    shell.primaryWallpaper = wallpaperSurface;
            }
            Component.onCompleted: syncPrimary()
            Connections {
                target: shell
                function onMainScreenChanged() { wallpaperSurface.syncPrimary(); }
            }
        }
    }

    WidgetLayer {
        id: widgetLayer
        workspace: shell.workspaces.find(ws => ws.is_active && ws.output === shell.mainScreen?.name) ?? null
        readonly property var activeSize: shell.windows[workspace?.active_window_id]?.layout?.window_size ?? [0, 0]
        screen: shell.mainScreen
        editing: shell.editingWidgets
        raised: !shell.overviewOpen && shell.clearedWorkspaces.includes(workspace?.id)
        overFullscreen: activeSize[0] >= shell.mainScreen?.width && activeSize[1] >= shell.mainScreen?.height
        windows: Object.values(shell.windows).filter(window => window.workspace_id === workspace?.id)
        monitor: shell.mainScreen
        outputWidth: shell.mainScreen?.width ?? 0
        outputHeight: shell.mainScreen?.height ?? 0
        overview: shell.overviewOpen
        mascotId: barLoader.item?.selectedMascot ?? "cat"
        onDone: shell.editWidgets(false)
    }

    Loader {
        id: barLoader
        active: shell.mainScreen !== null
        sourceComponent: NiraliaBar {
            screen: shell.mainScreen
            focusedOutput: shell.focusedOutput
            workspaces: shell.workspaces
            windowTitle: shell.windows[shell.focusedWindow]?.title ?? ""
            now: clock.date
            telemetry: shell.telemetry
            menu: shell.menu
            onToggle: name => shell.toggle(name)
            onClose: shell.menu = ""
            onEditWidgets: shell.editWidgets(true)
            onStatusRefresh: status.running = true
        }
    }

    NotificationPopups {
        screen: Quickshell.screens.find(screen => screen.name === shell.focusedOutput) ?? shell.mainScreen
    }

    IdleActions {}

    // Only built while it is open.
    LazyLoader {
        id: settingsWindow
        SettingsWindow {
            shell: shell
            function show(name: string): void {
                if (name) page = name;
                visible = true;
            }
            onVisibleChanged: if (!visible) Qt.callLater(() => settingsWindow.active = false)
        }
    }

    WallpaperGallery {
        screen: shell.mainScreen
        motionStatus: shell.primaryWallpaper?.motionStatus ?? ""
        motionError: shell.primaryWallpaper?.motionError ?? ""
        visible: shell.menu === "gallery" && shell.mainScreen !== null
        onClose: shell.menu = ""
    }
}
