pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import ".."

ColumnLayout {
    id: page
    spacing: 6
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: [...(adapter?.devices.values ?? [])].filter(device => device.paired || device.name && !/^([0-9A-F]{2}[-:]){5}/i.test(device.name))
                                       .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

    component Line: RowLayout {
        property alias name: label.text
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        Layout.minimumHeight: 38
        NiraliaText { id: label; Layout.fillWidth: true; font.pixelSize: 15; elide: Text.ElideRight }
    }

    ConsoleRule { Layout.fillWidth: true; section: "WI-FI" }
    Line {
        name: "Wi-Fi"
        Toggle { checked: Networking.wifiEnabled; Accessible.name: "Wi-Fi"; onToggled: Networking.wifiEnabled = checked }
    }
    Line {
        name: "Networks"
        NiraliaButton { text: "Choose a network"; selected: true; font.pixelSize: 14; onClicked: Settings.run("niralia network") }
        NiraliaButton { text: "Advanced"; font.pixelSize: 14; hint: "Addresses, VPN and saved networks"; onClicked: Settings.run("command -v nm-connection-editor >/dev/null && exec nm-connection-editor || niralia open terminal nmtui") }
    }
    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "BLUETOOTH" }
    NiraliaText { visible: !page.adapter; text: "No Bluetooth adapter found."; font.pixelSize: 13; color: Theme.muted; leftPadding: 6 }
    Line {
        visible: !!page.adapter
        name: "Bluetooth"
        NiraliaButton {
            visible: page.adapter?.enabled ?? false
            text: page.adapter?.discovering ? "Searching…" : "Search"
            selected: page.adapter?.discovering ?? false
            font.pixelSize: 14
            onClicked: page.adapter.discovering = !page.adapter.discovering
        }
        Toggle { checked: page.adapter?.enabled ?? false; Accessible.name: "Bluetooth"; onToggled: page.adapter.enabled = checked }
    }
    Repeater {
        model: ScriptModel { values: page.adapter?.enabled ? page.devices : [] }
        Line {
            id: line
            required property var modelData
            name: modelData.name
            NiraliaText {
                font.pixelSize: 13
                color: Theme.muted
                text: line.modelData.pairing ? "Pairing…" : line.modelData.connected ? "Connected" + (line.modelData.batteryAvailable ? "  " + Math.round(line.modelData.battery * 100) + "%" : "") : ""
            }
            NiraliaButton {
                font.pixelSize: 14
                selected: line.modelData.connected
                text: line.modelData.connected ? "Disconnect" : line.modelData.paired ? "Connect" : "Pair"
                onClicked: {
                    const device = line.modelData;
                    if (device.connected) device.disconnect();
                    else if (device.paired) device.connect();
                    else { device.trusted = true; device.pair(); }
                }
            }
            NiraliaButton { visible: line.modelData.paired; text: "×"; hint: "Forget"; Accessible.name: "Forget " + line.name; onClicked: line.modelData.forget() }
        }
    }
}
