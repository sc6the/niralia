pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell.Io
import ".."
import "../widgets"

Item {
    id: page
    implicitHeight: rows.implicitHeight
    readonly property string tool: Theme.home + "/.local/bin/niralia-font"
    property var fonts: ({packs: [], others: []})
    property string message: ""
    readonly property var matches: {
        const words = search.text.trim().toLowerCase();
        return words ? fonts.others.filter(name => name.toLowerCase().includes(words)).slice(0, 8) : [];
    }
    function use(name: string): void { selecting.exec([Theme.cli, "font", name]); }
    function edit(...words): void { message = ""; if (!editing.running) editing.exec([tool, ...words]); }
    function bring(files: var): void { edit("import", ...files.map(file => decodeURIComponent(String(file).replace("file://", "")))); }
    Component.onCompleted: listing.running = true

    Process {
        id: listing
        command: [page.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.fonts = JSON.parse(text); }
                catch (error) { page.message = "The fonts cannot be listed."; }
            }
        }
    }
    Process {
        id: selecting
        stderr: StdioCollector { id: refusal }
        onExited: code => { if (code) page.message = refusal.text.trim().replace("Niralia: ", ""); }
    }
    Process {
        id: editing
        stdout: StdioCollector { id: answer }
        stderr: StdioCollector { id: problem }
        onExited: code => {
            if (code) {
                page.message = problem.text.trim() || "This did not work.";
                return;
            }
            listing.running = true;
            search.clear();
            const added = answer.text.trim() ? JSON.parse(answer.text) : [];
            if (added.length)
                page.use(added[0]);
        }
    }
    FileDialog {
        id: chooser
        title: "Choose fonts"
        fileMode: FileDialog.OpenFiles
        nameFilters: ["Fonts and archives (*.ttf *.otf *.ttc *.otc *.zip *.tar *.gz *.xz *.zst *.bz2 *.7z)"]
        onAccepted: page.bring(selectedFiles)
    }

    ColumnLayout {
        id: rows
        width: parent.width
        spacing: 6
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            uniformCellWidths: true
            Repeater {
                model: page.fonts.packs
                SampleTile {
                    required property var modelData
                    text: modelData.name
                    note: modelData.installed ? "" : modelData.package ? modelData.name + " · install" : modelData.name + " · not installed"
                    sample: "Aa"
                    size: 22
                    family: modelData.installed ? modelData.ui : Theme.family
                    selected: Theme.fontPack === modelData.name
                    removable: modelData.added && !selected
                    onRemove: page.edit("remove", modelData.name)
                    onClicked: {
                        if (modelData.installed) page.use(modelData.name);
                        else if (modelData.package) Settings.run("niralia open terminal niralia-doctor --install " + modelData.package);
                        else page.message = "Download this font and add it with Install font.";
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8
            NiraliaButton { text: editing.running ? "Working…" : "Install font…"; selected: true; enabled: !editing.running; font.pixelSize: 14; onClicked: chooser.open() }
            WidgetField {
                id: search
                Layout.fillWidth: true
                font.pixelSize: 14
                placeholderText: "Or search the fonts on this computer"
                Accessible.name: placeholderText
                onAccepted: if (page.matches.length) page.edit("add", page.matches[0])
            }
            NiraliaButton { text: "󰑐"; font.pixelSize: 14; hint: "Look for fonts again"; Accessible.name: hint; onClicked: listing.running = true }
        }
        GridLayout {
            Layout.fillWidth: true
            visible: page.matches.length > 0
            columns: 4
            uniformCellWidths: true
            Repeater {
                model: page.matches
                SampleTile {
                    required property string modelData
                    text: modelData
                    sample: "Aa"
                    size: 22
                    family: modelData
                    onClicked: page.edit("add", modelData)
                }
            }
        }
        NiraliaText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: 12
            color: page.message ? Theme.danger : Theme.muted
            text: page.message || (search.text.trim() && !page.matches.length ? "No other installed font has this name."
                : "Font files or an archive of them. Terminals keep a font with equal letter widths if the new one has none.")
        }
    }
    DropArea { anchors.fill: parent; onDropped: event => { if (event.hasUrls) page.bring(event.urls); } }
}
