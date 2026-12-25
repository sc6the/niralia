pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import ".."

ColumnLayout {
    id: page
    spacing: 8
    readonly property var nodes: [...Pipewire.nodes.values].filter(node => node.audio)
    readonly property var outputs: nodes.filter(node => node.isSink && !node.isStream)
    readonly property var inputs: nodes.filter(node => !node.isSink && !node.isStream)
    readonly property var programs: nodes.filter(node => node.isSink && node.isStream)
    function label(node: var): string { return node.description || node.nickname || node.name; }
    PwObjectTracker { objects: page.nodes }

    component Level: RowLayout {
        id: level
        required property var node
        property string name: ""
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        spacing: 10
        NiraliaText { Layout.fillWidth: true; text: level.name; font.pixelSize: 15; elide: Text.ElideRight }
        NiraliaSlider {
            implicitWidth: 260
            to: 100
            enabled: !!level.node?.audio
            Accessible.name: level.name
            value: Math.round((level.node?.audio?.volume ?? 0) * 100)
            onMoved: level.node.audio.volume = value / 100
        }
        NiraliaText { Layout.preferredWidth: 44; text: Math.round((level.node?.audio?.volume ?? 0) * 100) + "%"; font.pixelSize: 14; color: Theme.muted }
        NiraliaButton {
            text: level.node?.audio?.muted ? "󰖁" : "󰕾"
            selected: level.node?.audio?.muted ?? false
            Accessible.name: selected ? "Unmute" : "Mute"
            onClicked: level.node.audio.muted = !level.node.audio.muted
        }
    }
    component Device: RowLayout {
        id: device
        property var nodes: []
        property var current
        property string name
        signal chosen(var node)
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        NiraliaText { Layout.fillWidth: true; text: device.name; font.pixelSize: 15 }
        Picker {
            implicitWidth: 380
            options: device.nodes.map(node => [node.id, page.label(node)])
            value: device.current?.id
            onChosen: id => device.chosen(device.nodes.find(node => node.id === id))
        }
    }

    ConsoleRule { Layout.fillWidth: true; section: "OUTPUT" }
    Device { name: "Device"; nodes: page.outputs; current: Pipewire.defaultAudioSink; onChosen: node => Pipewire.preferredDefaultAudioSink = node }
    Level { name: "Volume"; node: Pipewire.defaultAudioSink }
    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "INPUT" }
    Device { name: "Device"; nodes: page.inputs; current: Pipewire.defaultAudioSource; onChosen: node => Pipewire.preferredDefaultAudioSource = node }
    Level { name: "Microphone"; node: Pipewire.defaultAudioSource }
    ConsoleRule { Layout.fillWidth: true; Layout.topMargin: 12; section: "PROGRAMS"; visible: page.programs.length > 0 }
    Repeater {
        model: ScriptModel { values: page.programs }
        Level { required property var modelData; node: modelData; name: modelData.properties["application.name"] || page.label(modelData) }
    }
}
