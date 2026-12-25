import QtQuick
import Quickshell.Services.UPower
import ".."

WidgetBody {
    id: body
    readonly property var battery: UPower.displayDevice
    readonly property real charge: battery?.percentage ?? 0
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property color tone: charge < .2 && !charging ? Theme.danger : Theme.accent
    readonly property string text: Math.round(charge * 100) + "%"
    designWidth: look === "ring" ? 110 : 180
    designHeight: look === "ring" ? 110 : 48
    WidgetRing {
        visible: body.look === "ring"
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        value: body.charge
        color: body.tone
        Column {
            anchors.centerIn: parent
            spacing: -2 * body.u
            NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: body.charging ? "\u{f0084}" : "\u{f0079}"; color: body.tone; font.pixelSize: body.px(24) }
            NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: body.text; font.bold: true; font.pixelSize: body.px(17) }
        }
    }
    Row {
        visible: body.look === "bar"
        anchors.centerIn: parent
        spacing: 8 * body.u
        NiraliaText { anchors.verticalCenter: parent.verticalCenter; text: body.charging ? "\u{f0084}" : "\u{f0079}"; color: body.tone; font.pixelSize: body.px(20) }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 90 * body.u
            height: 12 * body.u
            radius: height / 2
            color: Qt.alpha(Theme.line, .55)
            Rectangle { width: Math.max(height, parent.width * body.charge); height: parent.height; radius: parent.radius; color: body.tone }
        }
        NiraliaText { anchors.verticalCenter: parent.verticalCenter; text: body.text; font.pixelSize: body.px(14) }
    }
}
