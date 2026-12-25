import QtQuick
import Quickshell
import ".."

WidgetBody {
    id: body
    designWidth: look === "icon" ? 64 : 130
    designHeight: look === "icon" ? 64 : 48
    NiraliaButton {
        anchors.fill: parent
        text: String(body.option("label") ?? "")
        Accessible.name: text
        hint: body.look === "icon" ? text : ""
        contentItem: Item {
            Row {
                anchors.centerIn: parent
                spacing: 8 * body.u
                NiraliaText { anchors.verticalCenter: parent.verticalCenter; text: String(body.option("icon") ?? ""); color: Theme.accent; font.pixelSize: body.px(body.look === "icon" ? 36 : 22) }
                NiraliaText { anchors.verticalCenter: parent.verticalCenter; visible: body.look === "label"; text: String(body.option("label") ?? ""); font.pixelSize: body.px(15) }
            }
        }
        onClicked: {
            const command = String(body.option("command") ?? "").trim();
            if (command)
                Quickshell.execDetached(["sh", "-c", command]);
        }
    }
}
