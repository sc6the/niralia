pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

QtObject {
    id: theme
    readonly property string home: Quickshell.env("HOME")
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
    readonly property string cli: home + "/.local/bin/niralia-theme"
    readonly property int cornerRadius: inner("menus")
    readonly property int panelRadius: radius("menus")
    readonly property string family: palette.font || "DotMatrix Mono Icons"
    readonly property string fontPack: palette.fontpack || ""
    property var fontPacks: []
    property var palette: ({})
    readonly property bool motionPaused: Settings.get("wallpaper.paused") === true || Settings.get("wallpaper.pauseOnBattery") === true && UPower.onBattery
    readonly property color paper: palette.paper || "#141c24"
    readonly property color surface: palette.surface || paper
    readonly property color wash: palette.wash || surface
    readonly property color line: palette.line || "#57717a"
    readonly property color ink: palette.ink || "#e4edf0"
    readonly property color muted: palette.muted || ink
    readonly property color accent: palette.accent || ink
    readonly property color second: palette.second || accent
    readonly property color danger: palette.danger || ink
    readonly property color glass: panel("menus")
    // Panels with much text are a little more solid.
    readonly property color sheet: Qt.alpha(paper, Math.min(1, Settings.part("menus", "opacity") / 100 + .08))

    function radius(part: string): int { return Settings.part(part, "rounding"); }
    // Buttons and rows inside a panel.
    function inner(part: string): int { return Math.max(0, radius(part) - 2); }
    function panel(part: string): color { return Qt.alpha(paper, Settings.part(part, "opacity") / 100); }
    function blur(part: string): bool { return Settings.part(part, "blur"); }
    function shadow(part: string): bool { return Settings.part(part, "shadow"); }
    readonly property real pace: (Settings.get("look.animations") ?? 100) / 100
    function time(duration: real): int { return Math.round(duration * pace); }

    function refresh(): void { data.reload(); }

    property FileView changeSignal: FileView {
        path: theme.config + "/niralia/changed"
        watchChanges: true
        onFileChanged: { reload(); theme.refresh(); }
    }

    property FileView packFile: FileView {
        id: packs
        path: theme.config + "/niralia/fonts.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { theme.fontPacks = JSON.parse(text()); }
            catch (error) { console.warn("Niralia fonts:", error); }
        }
    }

    property FileView sourceFile: FileView {
        id: data
        path: theme.config + "/niralia/current/state.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { theme.palette = JSON.parse(text()); }
            catch (error) { console.warn("Niralia palette:", error); }
        }
    }
}
