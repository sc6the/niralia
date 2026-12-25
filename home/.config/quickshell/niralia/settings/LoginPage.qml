pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."

ColumnLayout {
    id: page
    // "greetd", "sddm" or another display manager, from the systemd link.
    property string manager: ""
    property bool installed: false
    Process {
        running: true
        command: ["sh", "-c", "basename \"$(readlink /etc/systemd/system/display-manager.service)\" .service; test -x /usr/local/bin/niralia-login && echo yes"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                page.manager = lines[0];
                page.installed = lines[1] === "yes";
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            NiraliaText { text: page.manager === "greetd" && page.installed ? "Niralia login screen" : "Login by " + (page.manager || "another program"); font.pixelSize: 15 }
            NiraliaText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: 12
                color: Theme.muted
                text: page.installed ? "Wallpaper, colours, font and mascot follow the desktop. Switch with “sudo niralia-login greetd” or “sudo niralia-login sddm”."
                                     : "The Niralia login screen is not installed. Run install.sh --login to add it."
            }
        }
        NiraliaButton { text: "Preview"; selected: true; font.pixelSize: 14; onClicked: Settings.run("niralia-greeter-preview") }
    }
}
