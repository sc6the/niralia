pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import ".."

WidgetBody {
    id: body
    property int offset: 0
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    // Weeks start on Monday.
    readonly property int lead: (month.getDay() + 6) % 7
    designWidth: look === "month" ? 250 : look === "week" ? 330 : 120
    designHeight: look === "month" ? 250 : look === "week" ? 80 : 120
    SystemClock { id: clock; precision: SystemClock.Hours }

    component DayCell: Item {
        id: cell
        property date day
        property bool faded: false
        readonly property bool isToday: day.toDateString() === body.today.toDateString()
        height: 31 * body.u
        Rectangle { anchors.centerIn: parent; width: 28 * body.u; height: width; radius: width / 2; visible: cell.isToday; color: Theme.accent }
        NiraliaText { anchors.centerIn: parent; text: cell.day.getDate(); color: cell.isToday ? Theme.paper : Theme.ink; opacity: cell.faded ? .35 : 1; font.bold: cell.isToday; font.pixelSize: body.px(14) }
    }
    Column {
        visible: body.look === "month"
        anchors.centerIn: parent
        width: Math.min(parent.width, 250 * body.u)
        spacing: 3 * body.u
        Item {
            width: parent.width
            height: 30 * body.u
            NiraliaText {
                anchors { left: parent.left; leftMargin: 6 * body.u; verticalCenter: parent.verticalCenter }
                text: Qt.formatDate(body.month, "MMMM yyyy")
                color: Theme.accent
                font.bold: true
                font.pixelSize: body.px(16)
                TapHandler { onTapped: body.offset = 0 }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                NiraliaButton { text: "\u{f0141}"; Accessible.name: "Previous month"; font.pixelSize: body.px(18); padding: 4 * body.u; horizontalPadding: 6 * body.u; onClicked: body.offset-- }
                NiraliaButton { text: "\u{f0142}"; Accessible.name: "Next month"; font.pixelSize: body.px(18); padding: 4 * body.u; horizontalPadding: 6 * body.u; onClicked: body.offset++ }
            }
        }
        Grid {
            width: parent.width
            columns: 7
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                NiraliaText { required property string modelData; width: parent.width / 7; height: 22 * body.u; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.muted; font.pixelSize: body.px(12) }
            }
            Repeater {
                model: body.look === "month" ? 42 : 0
                DayCell {
                    required property int index
                    width: parent.width / 7
                    day: new Date(body.month.getFullYear(), body.month.getMonth(), index + 1 - body.lead)
                    faded: day.getMonth() !== body.month.getMonth()
                }
            }
        }
        WheelHandler {
            // Touchpads send many small steps, so count them up to a full one.
            property real turned: 0
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                turned += event.angleDelta.y;
                if (Math.abs(turned) >= 120) {
                    body.offset -= Math.sign(turned);
                    turned = 0;
                }
            }
        }
    }
    Row {
        visible: body.look === "week"
        anchors.centerIn: parent
        Repeater {
            model: body.look === "week" ? 7 : 0
            Column {
                id: slot
                required property int index
                readonly property date day: new Date(body.today.getFullYear(), body.today.getMonth(), body.today.getDate() - (body.today.getDay() + 6) % 7 + index)
                width: 46 * body.u
                spacing: 4 * body.u
                NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(slot.day, "ddd"); color: Theme.muted; font.pixelSize: body.px(13) }
                DayCell { width: parent.width; day: slot.day }
            }
        }
    }
    Column {
        visible: body.look === "day"
        anchors.centerIn: parent
        spacing: -6 * body.u
        NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(body.today, "dddd"); color: Theme.second; font.pixelSize: body.px(16) }
        NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: body.today.getDate(); color: Theme.accent; font.bold: true; font.pixelSize: body.px(62) }
        NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(body.today, "MMMM"); color: Theme.muted; font.pixelSize: body.px(14) }
    }
}
