pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: page
    property string message: ""
    property bool asking: false
    spacing: 8
    readonly property string script: Theme.home + "/.local/bin/niralia-settings"
    FileView { id: version; path: Quickshell.shellPath("VERSION"); blockLoading: true }
    Process {
        id: task
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: problem }
        onExited: code => page.message = (code ? problem.text : output.text).trim()
    }
    FileDialog {
        id: importer
        title: "Choose a settings file"
        nameFilters: ["Niralia settings (*.json)"]
        onAccepted: task.exec([page.script, "import", decodeURIComponent(String(selectedFile).replace("file://", ""))])
    }

    NiraliaText { text: "Niralia " + version.text().trim(); font.pixelSize: 20; font.bold: true; color: Theme.accent; leftPadding: 6 }
    NiraliaText { text: "A desktop shell for niri, made with Quickshell"; font.pixelSize: 13; color: Theme.muted; leftPadding: 6 }
    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "INSTALLATION" }
    RowLayout {
        NiraliaButton { text: "Check requirements"; font.pixelSize: 14; onClicked: { page.message = "Checking…"; task.exec([Theme.home + "/.local/bin/niralia-doctor"]); } }
        NiraliaButton { text: "Restart the shell"; font.pixelSize: 14; onClicked: Settings.run("niralia restart") }
        NiraliaButton { text: "Project page"; font.pixelSize: 14; onClicked: Settings.run("xdg-open https://github.com/sc6the/niralia") }
    }
    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "SETTINGS" }
    RowLayout {
        NiraliaButton { text: "Export"; font.pixelSize: 14; onClicked: task.exec([page.script, "export"]) }
        NiraliaButton { text: "Import"; font.pixelSize: 14; onClicked: importer.open() }
        NiraliaButton { visible: !page.asking; text: "Reset everything…"; font.pixelSize: 14; onClicked: page.asking = true }
        NiraliaButton { visible: page.asking; text: "Keep"; font.pixelSize: 14; onClicked: page.asking = false }
        NiraliaButton { visible: page.asking; text: "Reset"; selected: true; font.pixelSize: 14; onClicked: { page.asking = false; task.exec([page.script, "reset"]); } }
    }
    NiraliaText {
        visible: page.asking
        Layout.fillWidth: true
        leftPadding: 6
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Theme.danger
        text: "All settings and the widget layout go back to their defaults. A copy is saved first. Your niri files, wallpaper, font and mascot stay."
    }
    NiraliaText {
        visible: !!text
        Layout.fillWidth: true
        leftPadding: 6
        wrapMode: Text.Wrap
        font.pixelSize: 13
        text: page.message
    }
}
