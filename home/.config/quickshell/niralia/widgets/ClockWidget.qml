pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import ".."

WidgetBody {
    id: body
    readonly property bool seconds: look === "analog" && !!option("seconds")
    readonly property date now: clock.date
    designWidth: look === "wide" ? 520 : look === "stacked" ? 150 : look === "small" ? 170 : 180
    designHeight: look === "wide" ? 176 : look === "stacked" ? 262 : look === "small" ? 76 : 180

    SystemClock { id: clock; precision: body.seconds ? SystemClock.Seconds : SystemClock.Minutes }
    component Label: NiraliaText {
        property real size: 16
        font.pixelSize: body.px(size)
    }

    Row {
        visible: body.look === "wide"
        anchors.centerIn: parent
        spacing: 24 * body.u
        Row {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: Qt.formatDateTime(body.now, "HH"); size: 110; font.bold: true; color: Theme.accent }
            Label { text: ":"; size: 104; color: Theme.muted; width: implicitWidth * .62; horizontalAlignment: Text.AlignHCenter }
            Label { text: Qt.formatDateTime(body.now, "mm"); size: 110; font.bold: true; color: Theme.second }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(2, 4 * body.u)
            height: 96 * body.u
            radius: width / 2
            color: Qt.alpha(Theme.accent, .7)
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: Qt.formatDateTime(body.now, "MMMM").toUpperCase(); size: 19; font.bold: true; font.letterSpacing: 3 * body.u; color: Theme.second }
            Label { text: Qt.formatDateTime(body.now, "dd"); size: 42; color: Theme.accent }
            Label { text: Qt.formatDateTime(body.now, "dddd"); size: 17; color: Theme.muted }
        }
    }
    Column {
        visible: body.look === "stacked"
        anchors.centerIn: parent
        spacing: -14 * body.u
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(body.now, "HH"); size: 90; font.bold: true; color: Theme.accent }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(body.now, "mm"); size: 90; font.bold: true; color: Theme.second }
        Item { width: 1; height: 22 * body.u }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(body.now, "ddd d MMM"); size: 16; color: Theme.muted }
    }
    Column {
        visible: body.look === "small"
        anchors.centerIn: parent
        spacing: -2 * body.u
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(body.now, "HH:mm"); size: 44; font.bold: true; color: Theme.accent }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(body.now, "ddd d MMMM"); size: 14; color: Theme.muted }
    }
    Item {
        id: face
        visible: body.look === "analog"
        anchors.centerIn: parent
        width: Math.min(body.width, body.height)
        height: width
        readonly property real hours: body.now.getHours() % 12 + body.now.getMinutes() / 60
        Repeater {
            model: 12
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 30
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                    width: (parent.index % 3 ? 4 : 6) * body.u
                    height: (parent.index % 3 ? 4 : 14) * body.u
                    radius: width / 2
                    antialiasing: true
                    color: parent.index % 3 ? Theme.muted : Theme.accent
                }
            }
        }
        Item { anchors.fill: parent; rotation: face.hours * 30
            Rectangle { x: (parent.width - width) / 2; y: parent.height / 2 - height + width / 2; width: 10 * body.u; height: parent.height * .27; radius: width / 2; antialiasing: true; color: Theme.accent } }
        Item { anchors.fill: parent; rotation: body.now.getMinutes() * 6
            Rectangle { x: (parent.width - width) / 2; y: parent.height / 2 - height + width / 2; width: 7 * body.u; height: parent.height * .38; radius: width / 2; antialiasing: true; color: Theme.second } }
        Item { visible: body.seconds; anchors.fill: parent; rotation: body.now.getSeconds() * 6
            Rectangle { x: (parent.width - width) / 2; y: parent.height * .1; width: Math.max(1, 2 * body.u); height: parent.height * .46; antialiasing: true; color: Theme.danger } }
        Rectangle { anchors.centerIn: parent; width: 6 * body.u; height: width; radius: width / 2; color: Theme.paper }
    }
}
