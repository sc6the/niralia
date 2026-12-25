pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."

ColumnLayout {
    id: page
    property var kinds: ({})
    readonly property string script: Theme.home + "/.local/bin/niralia-open"
    spacing: 6
    Process {
        id: read
        running: true
        command: [page.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.kinds = JSON.parse(text); }
                catch (error) { console.warn("Niralia default apps:", error); }
            }
        }
    }
    Process { id: write; onExited: read.running = true }
    Repeater {
        model: [["browser", "Browser"], ["files", "File manager"], ["terminal", "Terminal"], ["editor", "Text editor"]]
        RowLayout {
            id: line
            required property var modelData
            readonly property string kind: modelData[0]
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.minimumHeight: 40
            NiraliaText { Layout.fillWidth: true; text: line.modelData[1]; font.pixelSize: 15 }
            Picker {
                options: (page.kinds[line.kind]?.apps ?? []).map(app => [app.id, app.name])
                value: Settings.get("apps." + line.kind) || page.kinds[line.kind]?.current
                onChosen: id => {
                    Settings.set("apps." + line.kind, id);
                    if (line.kind !== "terminal")
                        write.exec([page.script, "set", line.kind, id]);
                }
            }
        }
    }
    NiraliaText {
        Layout.fillWidth: true
        leftPadding: 6
        text: "Used by the dock, by keyboard shortcuts and by other programs that open links, folders and text files."
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Theme.muted
    }
}
