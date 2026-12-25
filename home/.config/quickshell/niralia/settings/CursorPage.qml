pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell.Io
import ".."

Item {
    id: page
    implicitHeight: rows.implicitHeight
    readonly property string tool: Theme.home + "/.local/bin/niralia-cursor"
    property var themes: []
    property string message: ""
    // Values in the user's own niri files win.
    readonly property bool fixed: Settings.niri.overrides?.cursorTheme !== undefined
    readonly property string current: fixed ? Settings.niri.overrides.cursorTheme : Settings.get("cursor.theme")
    readonly property var sizes: themes.find(theme => theme.theme === current)?.sizes ?? []
    // The theme to switch to when the running command is done.
    property string next: ""
    function work(theme: string, ...words): void {
        if (task.running)
            return;
        message = "";
        next = theme;
        task.exec([tool, ...words]);
    }
    function bring(file: url): void { work("", "import", decodeURIComponent(String(file).replace("file://", ""))); }
    Component.onCompleted: listing.running = true

    Process {
        id: listing
        command: [page.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.themes = JSON.parse(text); }
                catch (error) { page.message = "The pointers cannot be listed."; }
            }
        }
    }
    Process {
        id: task
        stdout: StdioCollector { id: answer }
        stderr: StdioCollector { id: problem }
        onExited: code => {
            if (code) {
                page.message = problem.text.trim() || "This did not work.";
                return;
            }
            const theme = page.next || (answer.text.trim() ? JSON.parse(answer.text)[0] : "");
            if (theme && !page.fixed)
                Settings.set("cursor.theme", theme);
            listing.running = true;
        }
    }
    FileDialog {
        id: chooser
        title: "Choose a pointer theme"
        nameFilters: ["Archives (*.zip *.tar *.gz *.tgz *.xz *.txz *.zst *.bz2 *.7z)"]
        onAccepted: page.bring(selectedFile)
    }
    FolderDialog { id: folders; title: "Choose the folder of a pointer theme"; onAccepted: page.bring(selectedFolder) }

    ColumnLayout {
        id: rows
        width: parent.width
        spacing: 6
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            uniformCellWidths: true
            Repeater {
                model: page.themes
                SampleTile {
                    required property var modelData
                    text: modelData.name
                    picture: modelData.preview
                    enabled: !page.fixed
                    selected: page.current === modelData.theme
                    removable: modelData.removable && !selected
                    onRemove: page.work("", "remove", modelData.theme)
                    onClicked: page.work(modelData.theme, "install", modelData.theme)
                }
            }
        }
        RowLayout {
            Layout.topMargin: 4
            spacing: 8
            NiraliaButton { text: task.running ? "Working…" : "Import archive…"; selected: true; enabled: !task.running; font.pixelSize: 14; onClicked: chooser.open() }
            NiraliaButton { text: "Import folder…"; enabled: !task.running; font.pixelSize: 14; onClicked: folders.open() }
        }
        NiraliaText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: 12
            color: page.message ? Theme.danger : Theme.muted
            text: page.message || (page.fixed ? "Set to " + page.current + " in your niri files, which the shell follows. See the niri page."
                : "Open apps may keep the old pointer until they start again." + (page.sizes.length ? " Sizes in this theme: " + page.sizes.join(", ") + ". Others use the nearest one." : ""))
        }
    }
    DropArea { anchors.fill: parent; onDropped: event => { if (event.hasUrls) page.bring(event.urls[0]); } }
}
