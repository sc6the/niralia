pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Everything that can be placed on the bar. The settings only store the keys and their order.
QtObject {
    id: elements
    required property var bar
    readonly property var catalog: [
        {key: "power", name: "Power", icon: "󰐥", zone: "left", component: power},
        {key: "network", name: "Network", icon: "󰖩", zone: "left", component: network},
        {key: "workspaces", name: "Workspaces", icon: "󰍹", zone: "left", component: workspaces},
        {key: "title", name: "Window title", icon: "󰖯", zone: "left", component: title},
        {key: "dock", name: "Mascot", icon: "󰄛", zone: "center", component: dock},
        {key: "clock", name: "Clock", icon: "󰥔", zone: "center", component: clock},
        {key: "memory", name: "Memory", icon: "󰍛", zone: "right", component: memory},
        {key: "volume", name: "Volume", icon: "󰕾", zone: "right", component: volume},
        {key: "battery", name: "Battery", icon: "󰁹", zone: "right", component: battery},
        {key: "tray", name: "Tray", icon: "󰍜", zone: "right", component: tray},
        {key: "notifications", name: "Notifications", icon: "󰂚", zone: "right", component: notifications},
        {key: "settings", name: "Settings", icon: "󰒓", zone: "right", component: settingsButton}
    ]
    function find(key: string): var { return catalog.find(entry => entry.key === key) ?? null; }

    // The saved zones without unknown or repeated elements.
    readonly property var layout: {
        const seen = new Set(), result = {};
        for (const zone of ["left", "center", "right"]) {
            result[zone] = (Settings.get("bar." + zone) ?? []).filter(key => {
                if (seen.has(key) || !find(key))
                    return false;
                seen.add(key);
                return true;
            });
        }
        return result;
    }
    function hidden(from: var): var {
        return catalog.filter(entry => !["left", "center", "right"].some(zone => from[zone].includes(entry.key)));
    }

    readonly property Component power: Component {
        BarButton {
            text: "󰐥"
            Accessible.name: "Session options"
            onClicked: { elements.bar.close(); Settings.run("niralia logout"); }
        }
    }
    readonly property Component network: Component {
        BarButton {
            text: elements.bar.telemetry.wired ? "󰈀" : elements.bar.telemetry.wifi ? "󰖩" : "󰖪"
            selected: elements.bar.menu === "wifi"
            Accessible.name: "Network"
            onHoveredChanged: if (hovered) elements.bar.hoverOpen("wifi")
            onClicked: elements.bar.clickMenu("wifi")
        }
    }
    readonly property Component workspaces: Component {
        Row {
            spacing: 5
            Repeater {
                model: elements.bar.workspaces.filter(w => w.output === (elements.bar.focusedOutput || elements.bar.screen?.name))
                              .sort((a, b) => a.idx - b.idx)
                BarButton {
                    id: workspace
                    required property var modelData
                    text: modelData.name || String(modelData.idx).padStart(2, "0")
                    selected: modelData.is_active
                    horizontalPadding: 8
                    Accessible.name: "Workspace " + text

                    contentItem: Item {
                        implicitWidth: Math.max(19, indexLabel.implicitWidth)
                        implicitHeight: indexLabel.implicitHeight + 6

                        NiraliaText {
                            id: indexLabel
                            anchors.centerIn: parent
                            text: workspace.text
                            font.bold: workspace.selected
                            color: workspace.selected ? Theme.ink : Theme.muted
                        }

                        Row {
                            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                            spacing: 2
                            opacity: workspace.selected ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.time(120) } }
                            Rectangle { width: 10; height: 2; color: Theme.accent }
                            Rectangle { width: 2; height: 2; color: Theme.accent }
                        }
                    }

                    background: Highlight {
                        strength: workspace.highlightStrength
                        active: workspace.hovered || workspace.visualFocus
                        pressed: workspace.down
                        focused: workspace.visualFocus
                    }

                    onClicked: Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(modelData.idx)])
                }
            }
        }
    }
    readonly property Component title: Component {
        Row {
            id: titleRow
            spacing: 8
            readonly property bool first: elements.bar.shownLayout.left[0] === "title" || !elements.bar.shownLayout.left.includes("title")
            NiraliaText { id: rule; text: "│"; color: Theme.line; visible: !titleRow.first; leftPadding: 3 }
            NiraliaText {
                width: Math.min(implicitWidth, Math.max(0, elements.bar.titleSpace - (rule.visible ? rule.width + 8 : 0)))
                elide: Text.ElideRight
                color: Theme.muted
                text: elements.bar.windowTitle || (elements.bar.editing ? "Window title" : "")
            }
        }
    }
    readonly property Component dock: Component {
        NiraliaButton {
            id: mascotButton
            Accessible.name: "Command dock"
            padding: 4
            horizontalPadding: 9
            implicitHeight: Math.max(33, implicitContentHeight + topPadding + bottomPadding)
            background: null
            contentItem: DockMascot {
                animate: mascotButton.visible && !(elements.bar.mediaShown && elements.bar.shownLayout.center.includes("dock"))
                charging: elements.bar.battery?.state === UPowerDeviceState.Charging
                lowBattery: elements.bar.battery?.state === UPowerDeviceState.Discharging && elements.bar.battery.percentage <= .20
                mascotId: elements.bar.selectedMascot
            }
            onHoveredChanged: if (hovered) elements.bar.hoverDock()
            onClicked: elements.bar.toggleDock()
        }
    }
    readonly property Component clock: Component {
        BarButton {
            readonly property string time: (Settings.get("bar.clock24") ? "HH:mm" : "h:mm") + (Settings.get("bar.seconds") ? ":ss" : "")
                                           + (Settings.get("bar.clock24") ? "" : " ap")
            text: Qt.formatDateTime(elements.bar.now, (Settings.get("bar.date") ? "ddd d MMM  " : "") + time)
            Accessible.name: "Clock"
            onClicked: elements.bar.toggleDock()
        }
    }
    readonly property Component memory: Component {
        BarButton {
            text: "󰍛 " + (elements.bar.telemetry.memory !== undefined ? elements.bar.telemetry.memory + "%" : "—")
            Accessible.name: "System monitor"
            onClicked: Settings.run("niralia open monitor")
        }
    }
    readonly property Component volume: Component {
        BarButton {
            readonly property var audio: elements.bar.outputAudio
            text: audio?.muted ? "󰖁" : (audio ? "󰕾 " + Math.round(audio.volume * 100) + "%" : "󰕾")
            Accessible.name: "Audio and brightness"
            selected: elements.bar.menu === "controls"
            onHoveredChanged: if (hovered) elements.bar.hoverOpen("controls")
            onClicked: elements.bar.clickMenu("controls")
        }
    }
    readonly property Component battery: Component {
        BarButton {
            // Missing hardware leaves no gap, but can still be moved while editing.
            readonly property bool present: elements.bar.battery?.isPresent ?? false
            readonly property bool useful: present || elements.bar.editing
            text: "󰁹 " + (present ? Math.round(elements.bar.battery.percentage * 100) + "%" : "—")
            selected: elements.bar.menu === "battery"
            Accessible.name: "Battery and power profiles"
            onHoveredChanged: if (hovered) elements.bar.hoverOpen("battery")
            onClicked: elements.bar.clickMenu("battery")
        }
    }
    readonly property Component tray: Component {
        BarButton {
            readonly property bool useful: elements.bar.trayCount > 0 || elements.bar.editing
            text: "󰍜 " + elements.bar.trayCount
            selected: elements.bar.menu === "tray"
            Accessible.name: "System tray"
            onHoveredChanged: if (hovered) elements.bar.hoverOpen("tray")
            onClicked: elements.bar.clickMenu("tray")
        }
    }
    readonly property Component notifications: Component {
        BarButton {
            id: bell
            text: (Notifications.silent ? "󰂛" : "󰂚") + (Notifications.count ? " " + Notifications.count : "")
            selected: elements.bar.menu === "notifications"
            Accessible.name: Notifications.silent ? "Notifications, do not disturb is on" : "Notifications"
            onHoveredChanged: if (hovered) elements.bar.hoverOpen("notifications")
            onClicked: elements.bar.clickMenu("notifications")
            Rectangle {
                visible: Notifications.silent
                anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
                width: 12
                height: 2
                color: Theme.danger
            }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: Notifications.toggleSilent() }
        }
    }
    readonly property Component settingsButton: Component {
        BarButton {
            text: "󰒓"
            Accessible.name: "Settings"
            onClicked: Settings.run("niralia settings")
        }
    }
}
