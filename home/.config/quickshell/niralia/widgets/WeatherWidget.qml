pragma ComponentBehavior: Bound
import QtQuick
import ".."

WidgetBody {
    id: body
    readonly property string city: String(option("city") ?? "")
    readonly property var report: WidgetWeather.reports[city] ?? null
    designWidth: look === "now" ? 170 : 252
    designHeight: look === "now" ? 76 : 190
    onCityChanged: WidgetWeather.refresh(city, false)
    Timer { interval: 300000; repeat: true; triggeredOnStart: true; running: !!body.city; onTriggered: WidgetWeather.refresh(body.city, false) }

    NiraliaText {
        anchors.fill: parent
        visible: !body.report?.now
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: !body.city ? "Set a city in the widget editor" : body.report?.error ?? "Loading…"
        color: Theme.muted
        font.pixelSize: body.px(14)
    }
    Column {
        visible: !!body.report?.now
        anchors.centerIn: parent
        width: body.look === "now" ? implicitWidth : parent.width
        spacing: 10 * body.u
        Row {
            spacing: 12 * body.u
            NiraliaText { anchors.verticalCenter: parent.verticalCenter; text: body.report?.now?.icon ?? ""; color: Theme.accent; font.pixelSize: body.px(44) }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                NiraliaText { text: (body.report?.temperature ?? "") + "°"; font.bold: true; font.pixelSize: body.px(28) }
                NiraliaText { text: body.look === "now" ? body.report?.place ?? "" : (body.report?.now?.name ?? "") + ", " + (body.report?.place ?? ""); color: Theme.muted; font.pixelSize: body.px(12) }
            }
        }
        Row {
            visible: body.look === "days"
            width: parent.width
            Repeater {
                model: body.look === "days" ? body.report?.days ?? [] : []
                Column {
                    id: day
                    required property var modelData
                    width: parent.width / 5
                    spacing: 3 * body.u
                    component Cell: NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: body.px(13) }
                    Cell { text: Qt.formatDate(new Date(day.modelData.day + "T12:00"), "ddd"); color: Theme.muted }
                    Cell { text: day.modelData.sky.icon; color: Theme.accent; font.pixelSize: body.px(24) }
                    Cell { text: day.modelData.high + "°" }
                    Cell { text: day.modelData.low + "°"; color: Theme.muted }
                }
            }
        }
    }
    TapHandler { onTapped: WidgetWeather.refresh(body.city, true) }
}
