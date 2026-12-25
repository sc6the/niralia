pragma ComponentBehavior: Bound
import QtCore as Core
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: bar
    required property string focusedOutput
    required property var workspaces
    required property string windowTitle
    required property date now
    required property var telemetry
    required property string menu
    signal toggle(string name)
    signal close()
    signal editWidgets()
    signal statusRefresh()
    readonly property var outputAudio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property int outputId: Pipewire.defaultAudioSink?.id ?? 0
    readonly property var battery: UPower.displayDevice
    readonly property font menuFont: Qt.font({family: Theme.family, pixelSize: 16})
    readonly property bool atTop: Settings.get("bar.position") === "top"
    readonly property bool floating: Settings.get("bar.floating") !== false
    readonly property int sideInset: floating ? Settings.get("bar.margin") ?? 10 : 0
    readonly property int edgeInset: floating ? Settings.get("bar.distance") ?? 6 : 0
    readonly property int popupOffset: edgeInset + height + 8
    readonly property bool dropdownOpen: menu !== "" && menu !== "gallery"
    property string selectedMascot: "cat"
    readonly property var mascotOptions: mascots.options

    // Used by the elements.
    readonly property BarElements elements: BarElements { bar: bar }
    readonly property alias player: dock.player
    readonly property alias dockPinned: dock.pinned
    readonly property alias trayCount: tray.count
    readonly property real mediaSpace: Math.max(98, Math.min(366, width - 2 * Math.max(leftZone.fixedWidth, rightZone.fixedWidth) - 34))
    readonly property bool mediaShown: media.playbackMix > .5
    readonly property real centerWidth: Math.max(centerZone.width, media.visible ? media.width : 0)
    readonly property real titleSpace: {
        const limit = Settings.get("bar.titleWidth") ?? 600;
        const side = shownLayout.left.includes("title") ? leftZone : shownLayout.right.includes("title") ? rightZone : null;
        if (!side)
            return Math.min(limit, width - 2 * Math.max(leftZone.fixedWidth, rightZone.fixedWidth) - Math.max(centerZone.fixedWidth, media.visible ? media.width : 0) - 40);
        return Math.min(limit, (width - centerWidth) / 2 - side.fixedWidth - 22);
    }

    // Name of the menu opened by hovering. Clicking its button clears this, which pins the menu.
    property string hoverMenu: ""
    property string hoveredKey: ""
    // Niri focuses on-demand surfaces when they map, so hover menus must not ask for focus.
    readonly property bool menuPinned: menu !== "" && hoverMenu === ""
    readonly property var owners: ({wifi: "network", controls: "volume", battery: "battery", tray: "tray", notifications: "notifications"})
    readonly property bool menuHovered: Object.values(owners).includes(hoveredKey) || wifiMenu.containsPointer
        || batteryMenu.containsPointer || controlsMenu.containsPointer || tray.containsPointer

    Core.Settings {
        id: dockPreferences
        location: Qt.resolvedUrl(Theme.config + "/niralia/mascot.ini")
        category: "Dock"
    }
    DockMascot { id: mascots; visible: false; animate: false; charging: false; lowBattery: false; mascotId: bar.selectedMascot }
    Component.onCompleted: selectMascot(dockPreferences.value("mascot", "cat"))

    function selectMascot(name: string): void {
        const key = mascots.options.some(option => option.key === name) ? name : "cat";
        selectedMascot = key;
        if (dockPreferences.value("mascot", "") === key)
            return;
        dockPreferences.setValue("mascot", key);
        dockPreferences.sync();
    }

    function hoverKey(key: string, hovered: bool): void {
        if (hovered)
            hoveredKey = key;
        else if (hoveredKey === key)
            hoveredKey = "";
    }
    function hoverOpen(name: string): void {
        if (Settings.get("bar.hover") === false || editing || menu === name || dock.pinned || menu !== "" && menu !== hoverMenu)
            return;
        dock.open = false;
        hoverMenu = name;
        toggle(name);
        if (hoverClose.running)
            hoverClose.restart();
    }
    function hoverDock(): void {
        if (editing)
            return;
        if (hoverMenu)
            close();
        if (!menu && Settings.get("bar.hover") !== false)
            dock.open = true;
    }
    function clickMenu(name: string): void {
        if (menu === name && hoverMenu === name)
            hoverMenu = "";
        else
            toggle(name);
    }
    function toggleDock(): void { if (!editing) dock.toggle(); }

    // Menus open beside the element they belong to, or in the middle if it is hidden.
    function place(popup: MenuPopup, key: string): void {
        const zone = [leftZone, centerZone, rightZone].find(zone => zone.keys.includes(key));
        const item = zone?.itemFor(key);
        const middle = (screen?.width ?? 0) / 2;
        popup.zone = zone?.name ?? "center";
        popup.ownerLeft = item ? sideInset + item.mapToItem(content, 0, 0).x : middle;
        popup.ownerRight = item ? popup.ownerLeft + item.width : middle;
    }

    // Keeps the last view while the panel animates closed.
    property bool notificationsView: false

    onMenuChanged: {
        if (menu === "notifications")
            notificationsView = true;
        else if (menu === "controls")
            notificationsView = false;
        const popup = ({wifi: wifiMenu, battery: batteryMenu, tray: tray, controls: controlsMenu, notifications: controlsMenu})[menu];
        if (popup)
            place(popup, owners[menu]);
        if (menu !== hoverMenu)
            hoverMenu = "";
    }

    Timer {
        id: hoverClose
        interval: 270
        running: bar.hoverMenu !== "" && !bar.menuHovered
        onTriggered: bar.close()
    }

    anchors { bottom: !atTop; top: atTop; left: true; right: true }
    margins { left: sideInset; right: sideInset; bottom: edgeInset; top: edgeInset }
    implicitHeight: Settings.get("bar.height") ?? 40
    WlrLayershell.namespace: "niralia-bar"
    color: "transparent"

    // Editing the layout. `draft` replaces the saved layout while something is dragged.
    property bool editing: false
    property var draft: null
    property string dragKey: ""
    property real dragX: 0
    property bool dropHidden: false
    readonly property var shownLayout: draft ?? elements.layout

    function startEditing(): void {
        close();
        dock.dismiss();
        editing = true;
    }
    function finishEditing(): void {
        cancelDrag();
        editing = false;
    }
    function without(key: string): var {
        const next = {};
        for (const zone of ["left", "center", "right"])
            next[zone] = elements.layout[zone].filter(other => other !== key);
        return next;
    }
    function save(layout: var): void {
        for (const zone of ["left", "center", "right"])
            Settings.set("bar." + zone, layout[zone]);
    }
    function resetLayout(): void {
        for (const zone of ["left", "center", "right"])
            Settings.reset("bar." + zone);
    }
    function add(key: string): void {
        const next = without(key);
        next[elements.find(key).zone].push(key);
        save(next);
    }
    // The place under the pointer, worked out from the other elements' widths alone.
    // Using their current positions would make them jump back and forth.
    function drag(key: string, x: real, away: bool): void {
        dragKey = key;
        dragX = x;
        dropHidden = away;
        const next = without(key);
        if (!away) {
            const name = x < width / 3 ? "left" : x > width * 2 / 3 ? "right" : "center";
            const zone = ({left: leftZone, center: centerZone, right: rightZone})[name];
            const widths = next[name].map(other => {
                const item = zone.itemFor(other);
                return item?.visible ? item.width + zone.spacing : 0;
            });
            const total = widths.reduce((sum, width) => sum + width, 0);
            let edge = name === "left" ? 5 : name === "right" ? width - 5 - total : (width - total) / 2;
            let index = 0;
            while (index < widths.length && x > edge + widths[index] / 2)
                edge += widths[index++];
            next[name].splice(index, 0, key);
        }
        if (JSON.stringify(next) !== JSON.stringify(draft))
            draft = next;
    }
    function dragFromShelf(key: string, position: point, popup: MenuPopup): void {
        // Past the panel, towards the bar.
        const onBar = popup.below ? position.y < popup.shadowPad - 4 : position.y > popup.height - popup.shadowPad + 4;
        drag(key, position.x + popup.panelX - popup.shadowPad - sideInset, !onBar);
    }
    function drop(): void {
        if (draft)
            save(draft);
        cancelDrag();
    }
    function cancelDrag(): void {
        draft = null;
        dragKey = "";
        dropHidden = false;
    }

    Item {
        id: content
        anchors.fill: parent

        GlassPanel {
            anchors.fill: parent
            color: Theme.panel("bar")
            radius: bar.floating ? Theme.radius("bar") : 0
        }
        MouseArea {
            anchors.fill: parent
            enabled: bar.dropdownOpen
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: bar.close()
        }
        // Shows the three zones while editing.
        Repeater {
            model: bar.editing ? 2 : 0
            Rectangle {
                required property int index
                x: Math.round(content.width * (index + 1) / 3)
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: parent.height - 14
                color: Theme.line
            }
        }

        BarZone {
            id: leftZone
            bar: bar
            name: "left"
            anchors { left: parent.left; leftMargin: 5; verticalCenter: parent.verticalCenter }
        }
        BarZone {
            id: centerZone
            bar: bar
            name: "center"
            anchors.centerIn: parent
            opacity: Math.max(0, 1 - media.playbackMix * 1.8)
            enabled: !media.enabled
        }
        MediaIsland {
            id: media
            anchors.centerIn: parent
            player: bar.player
            outputId: bar.outputId
            maximumWidth: bar.mediaSpace
            allowed: !bar.editing
            selected: bar.dockPinned
            onHoveredChanged: { bar.hoverKey("media", hovered); if (hovered) bar.hoverDock(); }
            onClicked: bar.toggleDock()
        }
        BarZone {
            id: rightZone
            bar: bar
            name: "right"
            anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
        }

        Rectangle {
            visible: bar.dragKey !== "" && !bar.dropHidden
            x: Math.max(0, Math.min(parent.width - width, bar.dragX - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: ghost.implicitWidth + 20
            height: parent.height - 6
            radius: Theme.inner("bar")
            color: Theme.wash
            border.color: Theme.accent
            NiraliaText {
                id: ghost
                readonly property var entry: bar.elements.find(bar.dragKey)
                anchors.centerIn: parent
                font.pixelSize: 14
                text: entry ? entry.icon + "  " + entry.name : ""
            }
        }
        MouseArea {
            id: editor
            property string pressedKey: ""
            property real startX: 0
            anchors.fill: parent
            enabled: bar.editing
            visible: enabled
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: pressed && pressedKey ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            function keyAt(x: real): string {
                for (const zone of [leftZone, centerZone, rightZone])
                    for (const key of zone.keys) {
                        const item = zone.itemFor(key), left = item?.mapToItem(content, 0, 0).x;
                        if (item?.visible && x >= left - 2 && x <= left + item.width + 2)
                            return key;
                    }
                return "";
            }
            onPressed: mouse => {
                pressedKey = keyAt(mouse.x);
                startX = mouse.x;
                if (mouse.button === Qt.RightButton && pressedKey) {
                    bar.save(bar.without(pressedKey));
                    pressedKey = "";
                }
            }
            onPositionChanged: mouse => {
                if (!pressedKey || !bar.dragKey && Math.abs(mouse.x - startX) < 6 && mouse.y > -6 && mouse.y < height + 6)
                    return;
                // Up into the panel hides the element.
                bar.drag(pressedKey, mouse.x, bar.atTop ? mouse.y > height + 20 : mouse.y < -20);
            }
            onReleased: {
                if (bar.dragKey)
                    bar.drop();
                pressedKey = "";
            }
            onCanceled: { bar.cancelDrag(); pressedKey = ""; }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: dismissLayer
            required property var modelData
            screen: modelData
            visible: bar.dropdownOpen && bar.hoverMenu === ""
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "niralia-menu-dismiss"
            color: "transparent"
            // Leave the bar's buttons clickable while a dropdown is open.
            mask: Region {
                intersection: Intersection.Xor
                x: bar.sideInset
                y: bar.atTop ? bar.edgeInset : dismissLayer.height - bar.edgeInset - bar.height
                width: dismissLayer.screen === bar.screen ? bar.width : 0
                height: bar.height
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: bar.close()
            }
        }
    }

    CommandDock {
        id: dock
        screen: bar.screen
        edgeOffset: bar.popupOffset
        now: bar.now
        barMenu: bar.menu
        selectedMascot: bar.selectedMascot
        mascotOptions: mascots.options
        sleepingMascot: mascots.preset.closed
        triggerHovered: bar.hoveredKey === "dock" || bar.hoveredKey === "media"
        onOpenChanged: if (open) bar.place(dock, bar.hoveredKey === "media" ? "media" : "dock")
        onClose: bar.close()
        onEditWidgets: bar.editWidgets()
        onEditBar: bar.startEditing()
        onSelectMascot: name => bar.selectMascot(name)
    }
    WifiDropdown {
        id: wifiMenu
        screen: bar.screen
        shown: bar.menu === "wifi"
        edgeOffset: bar.popupOffset
        textFont: bar.menuFont
        onCloseRequested: bar.close()
        onNetworkChanged: bar.statusRefresh()
        onPasswordNetworkChanged: if (passwordNetwork) bar.hoverMenu = ""
    }
    BatteryDropdown {
        id: batteryMenu
        screen: bar.screen
        shown: bar.menu === "battery" && (bar.battery?.isPresent ?? false)
        battery: bar.battery
        edgeOffset: bar.popupOffset
        textFont: bar.menuFont
    }
    ControlPanel {
        id: controlsMenu
        now: bar.now
        acceptsFocus: bar.menuPinned
        screen: bar.screen
        shown: bar.menu === "controls" || bar.menu === "notifications"
        showNotifications: bar.notificationsView
        edgeOffset: bar.popupOffset
        telemetry: bar.telemetry
        onRefresh: bar.statusRefresh()
        onClose: bar.close()
    }
    TrayMenu {
        id: tray
        screen: bar.screen
        requested: bar.menu === "tray"
        pinned: bar.menuPinned
        edgeOffset: bar.popupOffset
        onClose: bar.close()
    }
    BarShelf {
        id: shelf
        bar: bar
        screen: bar.screen
        shown: bar.editing
        edgeOffset: bar.popupOffset
        ownerLeft: (screen?.width ?? 0) / 2
        ownerRight: ownerLeft
    }
}
