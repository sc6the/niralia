pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: page
    readonly property var state: Settings.niri
    readonly property var overrides: state.overrides ?? ({})
    readonly property var names: ({rounding: "Rounding", gaps: "Gaps", blur: "Blur", shadow: "Shadow", inactive: "Opacity of unfocused windows", cursorTheme: "Cursor", cursorSize: "Cursor size"})
    property string message: ""
    property bool asking: false
    spacing: 8

    component Hint: NiraliaText {
        Layout.fillWidth: true
        leftPadding: 6
        rightPadding: 6
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Theme.muted
    }
    Process {
        id: task
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: problem }
        onExited: code => page.message = code ? problem.text.trim() : output.text.split("\n").filter(line => /^(Backup|Changes)/.test(line)).join("\n")
    }
    Process { running: true; command: [Theme.home + "/.local/bin/niralia-niri", "status"] }
    function run(...words): void {
        message = "";
        task.exec([Theme.home + "/.local/bin/niralia-niri", ...words]);
    }

    ConsoleRule { Layout.fillWidth: true; section: "NIRIMOD" }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            NiraliaText { text: "nirimod"; font.pixelSize: 15 }
            NiraliaText {
                Layout.fillWidth: true
                text: "Window rules, keyboard shortcuts, monitors, input and everything else in niri"
                font.pixelSize: 12
                color: Theme.muted
                wrapMode: Text.Wrap
            }
        }
        NiraliaButton {
            font.pixelSize: 14
            selected: true
            text: page.state.nirimod ? "Open nirimod" : "Install nirimod"
            onClicked: Settings.run(page.state.nirimod ? "exec nirimod" : "niralia open terminal niralia-doctor --install nirimod")
        }
    }

    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "YOUR CHANGES" }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        NiraliaText { Layout.fillWidth: true; text: "Use my own niri changes"; font.pixelSize: 15 }
        Toggle {
            enabled: !task.running
            checked: page.state.custom !== false
            Accessible.name: "Use my own niri changes"
            onToggled: {
                page.run("custom", checked ? "on" : "off");
                checked = Qt.binding(() => page.state.custom !== false);
            }
        }
    }
    Hint { text: "Changes made with nirimod or by hand win over the shell's look, and the shell follows them. Switched off, they are put aside and niri uses the shell's defaults until you switch them on again. Monitors and input devices always stay as they are." }
    Hint {
        visible: Object.keys(page.overrides).length > 0
        color: Theme.ink
        text: "Followed from your niri files:  " + Object.entries(page.overrides).map(([key, value]) =>
            page.names[key] + " " + (value === true ? "on" : value === false ? "off" : typeof value === "string" ? value : value + (key === "inactive" ? "%" : " px"))).join(",  ")
    }
    Hint {
        visible: page.state.custom !== false && (page.state.changed ?? []).length > 0
        text: "Different from the defaults:  " + (page.state.changed ?? []).join(",  ")
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        Layout.topMargin: 4
        NiraliaText { Layout.fillWidth: true; text: "Go back to the shell's defaults"; font.pixelSize: 15 }
        NiraliaButton { visible: !page.asking; text: "Reset…"; font.pixelSize: 14; enabled: !task.running; onClicked: page.asking = true }
        NiraliaButton { visible: page.asking; text: "Keep"; font.pixelSize: 14; onClicked: page.asking = false }
        NiraliaButton { visible: page.asking; text: "Reset niri"; selected: true; font.pixelSize: 14; onClicked: { page.asking = false; page.run("reset"); } }
    }
    Hint { visible: page.asking; color: Theme.danger; text: "This replaces your window rules, keyboard shortcuts and layout. A copy is saved first." }
    Hint { visible: !!page.message; color: Theme.ink; text: page.message }

    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "FILES" }
    RowLayout {
        NiraliaButton { text: "Open configuration folder"; font.pixelSize: 14; onClicked: Settings.run("exec xdg-open \"${XDG_CONFIG_HOME:-$HOME/.config}/niri\"") }
        NiraliaButton { text: "Show keyboard shortcuts"; font.pixelSize: 14; onClicked: Settings.run("exec sh \"${XDG_CONFIG_HOME:-$HOME/.config}/niri/show-keybinds.sh\"") }
    }
}
