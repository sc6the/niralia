pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

MenuPopup {
    id: panel
    required property date now
    required property bool showNotifications
    required property bool acceptsFocus
    required property var telemetry
    readonly property var output: Pipewire.defaultAudioSink?.audio ?? null
    property int brightnessPreview: -1
    readonly property bool containsPointer: panelHover.hovered || volume.pressed || brightness.pressed || panelMedia.scrubbing
    signal refresh()
    signal close()

    dense: true
    WlrLayershell.namespace: "niralia-controls"
    WlrLayershell.keyboardFocus: acceptsFocus ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    panelWidth: 406
    panelHeight: contents.implicitHeight + 30

    HoverHandler { id: panelHover }

    function run(command: var): void {
        if (!action.running) action.exec(command);
    }

    PwObjectTracker { objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : [] }
    Timer {
        id: brightnessCommit
        interval: 95
        onTriggered: brightnessAction.exec(["brightnessctl", "-c", "backlight", "set",
                                            panel.brightnessPreview + "%", "--min-value=1"])
    }
    Timer {
        id: brightnessReset
        interval: 900
        onTriggered: panel.brightnessPreview = -1
    }
    Process {
        id: brightnessAction
        onExited: { panel.refresh(); brightnessReset.restart(); }
    }
    Process { id: action; onExited: panel.refresh() }

    Item {
        anchors.fill: parent
        Keys.onEscapePressed: panel.close()
        ColumnLayout {
            id: contents
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 15 }
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                ConsoleHeading {
                    Layout.fillWidth: true
                    title: panel.showNotifications ? "NOTIFICATIONS" : "SESSION CONTROLS"
                    mood: panel.showNotifications ? "(•‿•)" : "(｀・ω・´)"
                }
                NiraliaButton { text: "×"; Accessible.name: "Close"; onClicked: panel.close() }
            }
            ColumnLayout {
                visible: !panel.showNotifications
                Layout.fillWidth: true
                spacing: 8
                ConsoleRule { Layout.fillWidth: true; section: "OUTPUT" }
                RowLayout {
                    Layout.fillWidth: true
                    NiraliaText { text: "󰕾  Audio"; Layout.preferredWidth: 112 }
                    NiraliaSlider {
                        id: volume
                        Layout.fillWidth: true
                        Accessible.name: "Output volume"
                        to: 100
                        enabled: !!panel.output
                        value: Math.round((panel.output?.volume ?? 0) * 100)
                        onMoved: if (panel.output) panel.output.volume = value / 100
                    }
                    NiraliaText {
                        Layout.preferredWidth: 42
                        text: panel.output ? Math.round(volume.value) + "%" : "—"
                        color: Theme.muted
                    }
                    NiraliaButton {
                        text: panel.output?.muted ? "󰖁" : "󰕾"
                        Accessible.name: panel.output?.muted ? "Unmute" : "Mute"
                        selected: panel.output?.muted ?? false
                        enabled: !!panel.output
                        onClicked: panel.output.muted = !panel.output.muted
                    }
                }
                RowLayout {
                    visible: !!panel.telemetry.brightness
                    Layout.fillWidth: true
                    NiraliaText { text: "󰃠  Display"; Layout.preferredWidth: 112 }
                    NiraliaSlider {
                        id: brightness
                        Layout.fillWidth: true
                        Accessible.name: "Display brightness"
                        from: 1
                        to: 100
                        value: panel.brightnessPreview >= 0 ? panel.brightnessPreview
                                                            : parseInt(panel.telemetry.brightness || "1", 10)
                        function commit(): void {
                            panel.brightnessPreview = value;
                            brightnessCommit.restart();
                        }
                        onMoved: if (!pressed) commit()
                        onPressedChanged: if (!pressed) Qt.callLater(commit)
                    }
                    NiraliaText {
                        Layout.preferredWidth: 42
                        text: Math.round(brightness.value) + "%"
                        color: Theme.muted
                    }
                    Item { Layout.preferredWidth: 32 }
                }
                NiraliaText {
                    Layout.fillWidth: true
                    text: "󰍛  Memory " + (panel.telemetry.memory ?? "—") + "%   │   Load " + (panel.telemetry.load ?? "—")
                    color: Theme.muted
                }
                ConsoleRule { Layout.fillWidth: true; section: "NOW PLAYING" }
                DockMedia { id: panelMedia; Layout.fillWidth: true; expanded: panel.visible && !panel.showNotifications }
            }
            NotificationList { Layout.fillWidth: true; visible: panel.showNotifications; now: panel.now }
        }
    }
}
