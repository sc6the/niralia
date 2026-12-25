pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import ".."

// Every page of the settings window as data, so that the search covers all of them.
QtObject {
    id: pages
    required property var shell

    readonly property var parts: [
        {key: "windows", name: "Windows", values: ["rounding", "opacity", "blur", "shadow"], hint: "Opacity applies to the terminal and file manager"},
        {key: "bar", name: "Bar", values: ["rounding", "opacity", "blur", "shadow"]},
        {key: "menus", name: "Menus and dock", values: ["rounding", "opacity", "blur", "shadow"]},
        {key: "widgets", name: "Widgets", values: ["rounding", "opacity"], hint: "Applies to widgets with the Synced shape"},
        {key: "notifications", name: "Notifications", values: ["rounding", "opacity", "blur", "shadow"]},
        {key: "launcher", name: "App launcher", values: ["rounding", "opacity", "blur"]},
        {key: "power", name: "Session menu", values: ["rounding", "opacity", "blur"]},
        {key: "lock", name: "Lock screen", values: ["rounding", "opacity"]},
        {key: "login", name: "Login screen", values: ["rounding", "opacity"]}
    ]
    readonly property var valueRows: ({
        rounding: {name: "Rounding", type: "slider", from: 0, to: 28, unit: " px"},
        opacity: {name: "Opacity", type: "slider", from: 30, to: 100, unit: "%"},
        blur: {name: "Blur what is behind", type: "switch"},
        shadow: {name: "Shadow", type: "switch"}
    })
    function followed(key: string, text: string): var {
        // Values set in niri itself win, so the control would do nothing.
        return {enabled: () => Settings.niri.overrides?.[key] === undefined,
                hint: () => Settings.niri.overrides?.[key] === undefined ? text : "Set to " + Settings.niri.overrides[key] + " in your niri files, which the shell follows. See the niri page."};
    }
    function partRows(): var {
        const rows = [];
        for (const part of parts) {
            rows.push({type: "switch", name: part.name, hint: part.hint ?? "",
                       read: () => Settings.follows(part.key), write: follow => Settings.setFollow(part.key, follow)});
            for (const key of part.values)
                rows.push(Object.assign({path: "parts." + part.key + "." + key, when: () => !Settings.follows(part.key)}, valueRows[key],
                                        {name: "      " + valueRows[key].name, words: part.name, read: () => Settings.part(part.key, key)}));
        }
        return rows;
    }
    function idleRows(prefix: string, when: var): var {
        const path = name => "power." + (prefix ? prefix + name[0].toUpperCase() + name.slice(1) : name);
        return [["dim", "Dim the screen after"], ["lock", "Lock after"], ["screenOff", "Turn the screen off after"], ["suspend", "Suspend after"]]
            .map(([key, name]) => ({type: "slider", path: path(key), name: name, from: 0, to: 60, unit: " min", zero: "Never", when: when}));
    }
    function script(name: string): string { return Theme.home + "/.local/bin/" + name; }

    readonly property var list: [
        {key: "profile", name: "Profile", icon: "󰀄", rows: [
            {type: "page", name: "Name and picture", words: "avatar photo account user", component: profile},
            {type: "choice", path: "login.picture", name: "On the login screen", options: [["photo", "Picture"], ["mascot", "Mascot"]]}
        ]},
        {key: "look", name: "Appearance", icon: "󰏘", rows: [
            {type: "section", name: "Shared look"},
            Object.assign({path: "look.rounding"}, valueRows.rounding, followed("rounding", "Windows, bar, menus, widgets and everything else that follows")),
            Object.assign({path: "look.gaps", type: "slider", name: "Gaps", from: 0, to: 48, unit: " px"}, followed("gaps", "Between windows, and around widgets and notifications")),
            Object.assign({path: "look.opacity"}, valueRows.opacity, {hint: "Panels, terminal and file manager"}),
            Object.assign({path: "look.blur"}, valueRows.blur, followed("blur", "")),
            Object.assign({path: "look.shadow"}, valueRows.shadow, followed("shadow", "")),
            {type: "slider", path: "look.animations", name: "Animation length", from: 0, to: 200, step: 10, unit: "%", zero: "Off", hint: "Menus and windows"},
            {type: "section", name: "Follow the shared look"},
            ...partRows(),
            {type: "section", name: "Unfocused windows"},
            {type: "switch", path: "windows.fadeInactive", name: "Fade unfocused windows"},
            {type: "slider", path: "windows.inactiveOpacity", name: "Opacity when unfocused", from: 30, to: 100, unit: "%", when: () => Settings.get("windows.fadeInactive"),
             enabled: () => Settings.niri.overrides?.inactive === undefined,
             hint: () => Settings.niri.overrides?.inactive === undefined ? "" : "Set to " + Settings.niri.overrides.inactive + "% in your niri files. See the niri page."},
            {type: "section", name: "Mascot"},
            {type: "page", name: "Mascot", component: mascotPage}
        ]},
        {key: "font", name: "Font and cursor", icon: "󰛖", rows: [
            {type: "section", name: "Font"},
            {type: "page", name: "Font", words: "typeface letters install import", component: fontPage},
            {type: "section", name: "Cursor"},
            Object.assign({path: "cursor.size", type: "slider", name: "Cursor size", words: "pointer mouse", from: 16, to: 96, step: 4, unit: " px"}, followed("cursorSize", "")),
            {type: "page", name: "Cursor", words: "pointer mouse theme import", component: cursorPage}
        ]},
        {key: "wallpaper", name: "Wallpaper", icon: "󰸉", rows: [
            {type: "button", name: "Wallpaper", hint: "The colours of the whole desktop come from it", label: "Open gallery", run: () => Settings.run("niralia wallpapers")},
            {type: "switch", path: "wallpaper.paused", name: "Pause moving wallpapers"},
            {type: "switch", path: "wallpaper.pauseOnBattery", name: "Pause on battery", hint: "Shows the still picture instead, which saves power"},
            {type: "switch", path: "wallpaper.fitScreen", name: "Fit videos to the screen", hint: "Plays a smaller copy of videos larger than the screen. The original is kept"}
        ]},
        {key: "bar", name: "Bar", icon: "󰍜", rows: [
            {type: "button", name: "Elements", hint: "Drag elements between left, centre and right, or hide them", label: "Edit layout", run: () => Settings.run("niralia bar")},
            {type: "choice", path: "bar.position", name: "Position", options: [["bottom", "Bottom"], ["top", "Top"]]},
            {type: "slider", path: "bar.height", name: "Height", from: 34, to: 60, unit: " px"},
            {type: "switch", path: "bar.floating", name: "Floating", hint: "Off attaches the bar to the screen edge"},
            {type: "slider", path: "bar.margin", name: "Space at the sides", from: 0, to: 300, unit: " px", when: () => Settings.get("bar.floating")},
            {type: "slider", path: "bar.distance", name: "Distance from the edge", from: 0, to: 40, unit: " px", when: () => Settings.get("bar.floating")},
            {type: "switch", path: "bar.hover", name: "Open menus by hovering", hint: "Off opens them with a click only"},
            {type: "slider", path: "bar.titleWidth", name: "Longest window title", from: 80, to: 900, step: 20, unit: " px"},
            {type: "section", name: "Clock"},
            {type: "switch", path: "bar.clock24", name: "24-hour clock"},
            {type: "switch", path: "bar.date", name: "Show the date", hint: "In the clock element of the bar"},
            {type: "switch", path: "bar.seconds", name: "Show seconds", hint: "In the clock element of the bar"}
        ]},
        {key: "dock", name: "Dock", icon: "󰀻", rows: [
            {type: "switch", path: "dock.media", name: "Show the media player"},
            {type: "section", name: "Shortcuts"},
            {type: "page", name: "Shortcuts", component: shortcuts}
        ]},
        {key: "widgets", name: "Widgets", icon: "\u{f056e}", rows: [
            {type: "switch", path: "widgets.enabled", name: "Show desktop widgets"},
            {type: "button", name: "Arrange", hint: "Add, move, resize and style widgets", label: "Edit widgets", run: () => Settings.run("niralia widgets"), when: () => Settings.get("widgets.enabled")},
            {type: "switch", path: "widgets.hideCovered", name: "Hide covered widgets", hint: "A widget behind a window is not drawn, which saves power"},
            {type: "switch", path: "widgets.visualiser", name: "Move with the music", hint: "Off keeps the wave still and stops listening to the sound"}
        ]},
        {key: "notifications", name: "Notifications", icon: "󰂚", rows: [
            {type: "switch", path: "notifications.dnd", name: "Do not disturb", hint: "Only critical messages pop up. All others are kept in the list"},
            {type: "picker", path: "notifications.position", name: "Position", options: [["top-left", "Top left"], ["top", "Top"], ["top-right", "Top right"], ["bottom-left", "Bottom left"], ["bottom", "Bottom"], ["bottom-right", "Bottom right"]]},
            {type: "slider", path: "notifications.timeout", name: "Show for", from: 0, to: 30, unit: " s", zero: "Until closed", hint: "Unless the program asks for another time"},
            {type: "slider", path: "notifications.visible", name: "At most on screen", from: 1, to: 8},
            {type: "slider", path: "notifications.history", name: "Keep in the list", from: 5, to: 200, step: 5},
            {type: "section", name: "Programs"},
            {type: "page", name: "Muted programs", component: muted},
            {type: "button", name: "Try it", label: "Send a test", run: () => Settings.run("notify-send -a Niralia 'Hello' 'This is what a notification looks like.'")}
        ]},
        {key: "sound", name: "Sound", icon: "󰕾", rows: [{type: "page", name: "Output, input, volume, microphone", component: sound}]},
        {key: "network", name: "Connections", icon: "󰖩", rows: [{type: "page", name: "Wi-Fi and Bluetooth", component: network}]},
        {key: "power", name: "Power", icon: "󰁹", rows: [
            {type: "choice", name: "Power profile", hint: "Needs power-profiles-daemon", options: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"]].concat(
                PowerProfiles.hasPerformanceProfile ? [[PowerProfile.Performance, "Performance"]] : []),
             read: () => PowerProfiles.profile, write: profile => PowerProfiles.profile = profile},
            {type: "section", name: "When nothing happens"},
            ...idleRows("", null),
            {type: "switch", path: "power.separateBattery", name: "Other times on battery"},
            ...idleRows("battery", () => Settings.get("power.separateBattery")),
            {type: "switch", path: "power.respectInhibitors", name: "Wait for videos and calls", hint: "Programs can ask to keep the screen on"},
            {type: "section", name: "Sleep"},
            {type: "switch", path: "power.lockBeforeSleep", name: "Lock before suspend"}
        ]},
        {key: "apps", name: "Default apps", icon: "󰏌", rows: [{type: "page", name: "Browser, files, terminal, editor", component: apps}]},
        {key: "login", name: "Login screen", icon: "󰌾", rows: [
            {type: "page", name: "Login screen", component: login},
            {type: "switch", path: "login.clock24", name: "24-hour clock"},
            {type: "switch", path: "login.rememberUser", name: "Remember the last user"},
            {type: "switch", path: "login.rememberSession", name: "Remember the last session"}
        ]},
        {key: "niri", name: "niri", icon: "󰖲", rows: [{type: "page", name: "nirimod, own changes, reset, keyboard shortcuts", component: niri}]},
        {key: "about", name: "About", icon: "󰋽", rows: [{type: "page", name: "Version, check, export, import, reset", component: about}]}
    ]

    readonly property Component profile: Component { ProfilePage { shell: pages.shell } }
    readonly property Component fontPage: Component { FontPage {} }
    readonly property Component mascotPage: Component { MascotPage { shell: pages.shell } }
    readonly property Component cursorPage: Component { CursorPage {} }
    readonly property Component shortcuts: Component { ShortcutsPage {} }
    readonly property Component muted: Component { MutedApps {} }
    readonly property Component sound: Component { SoundPage {} }
    readonly property Component network: Component { NetworkPage {} }
    readonly property Component apps: Component { AppsPage {} }
    readonly property Component niri: Component { NiriPage {} }
    readonly property Component login: Component { LoginPage {} }
    readonly property Component about: Component { AboutPage {} }
}
