pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../widgets"

RowLayout {
    id: page
    required property var shell
    property string message: ""
    spacing: 24
    function use(file: url): void {
        message = "";
        task.exec([Theme.home + "/.local/bin/niralia-profile", "picture", decodeURIComponent(String(file).replace("file://", ""))]);
    }
    Process {
        id: task
        stderr: StdioCollector { id: problem }
        onExited: code => page.message = code ? problem.text.trim() : ""
    }
    FileDialog {
        id: chooser
        title: "Choose a picture"
        nameFilters: ["Pictures (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.avif)"]
        onAccepted: page.use(selectedFile)
    }

    Portrait {
        id: portrait
        Layout.preferredWidth: 132
        Layout.preferredHeight: 132
        Layout.margins: 6
        mascotId: page.shell.bar?.selectedMascot ?? "cat"
        border.width: drop.containsDrag ? 3 : 0
        border.color: Theme.accent
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: "Change picture"
            onClicked: chooser.open()
        }
        DropArea { id: drop; anchors.fill: parent; onDropped: event => { if (event.hasUrls) page.use(event.urls[0]); } }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        NiraliaText { text: "Name"; font.pixelSize: 13; color: Theme.muted }
        WidgetField {
            Layout.fillWidth: true
            Layout.maximumWidth: 340
            font.pixelSize: 17
            text: Settings.get("profile.name") ?? ""
            placeholderText: "Your name"
            maximumLength: 60
            Accessible.name: "Name"
            onEditingFinished: if (text.trim() !== Settings.get("profile.name")) Settings.set("profile.name", text.trim())
        }
        RowLayout {
            Layout.topMargin: 4
            NiraliaButton { text: task.running ? "Saving…" : "Choose picture"; selected: true; enabled: !task.running; font.pixelSize: 14; onClicked: chooser.open() }
            NiraliaButton { visible: portrait.found; enabled: !task.running; text: "Remove"; font.pixelSize: 14; onClicked: task.exec([Theme.home + "/.local/bin/niralia-profile", "remove"]) }
        }
        NiraliaText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: 12
            color: page.message ? Theme.danger : Theme.muted
            text: page.message || "Shown on the login screen. You still sign in as “" + Settings.account + "”."
        }
    }
}
