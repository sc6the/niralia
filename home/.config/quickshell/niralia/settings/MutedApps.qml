pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: page
    readonly property var muted: Settings.get("notifications.muted") ?? []
    NiraliaText {
        visible: !Notifications.apps.length
        text: "Programs appear here after their first notification."
        font.pixelSize: 13
        color: Theme.muted
        leftPadding: 6
    }
    Repeater {
        model: Notifications.apps
        RowLayout {
            id: line
            required property string modelData
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.preferredHeight: 38
            NiraliaText { Layout.fillWidth: true; text: line.modelData; font.pixelSize: 15 }
            NiraliaText { text: page.muted.includes(line.modelData) ? "Muted" : "Pops up"; font.pixelSize: 13; color: Theme.muted }
            Toggle {
                checked: !page.muted.includes(line.modelData)
                Accessible.name: line.modelData
                onToggled: Settings.set("notifications.muted", checked ? page.muted.filter(app => app !== line.modelData) : page.muted.concat(line.modelData))
            }
        }
    }
}
