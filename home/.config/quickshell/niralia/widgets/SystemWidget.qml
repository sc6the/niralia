pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import ".."

WidgetBody {
    id: body
    designWidth: look === "rings" ? 300 : look === "graph" ? 316 : 252
    designHeight: look === "rings" ? 84 : look === "graph" ? 136 : 186
    readonly property var meters: [
        {icon: "\u{f061a}", name: "CPU", value: WidgetStats.cpu, extra: WidgetStats.temperature ? WidgetStats.temperature + "°" : ""},
        {icon: "\u{f08ae}", name: "GPU", value: WidgetStats.gpu, extra: ""},
        {icon: "\u{f035b}", name: "Memory", value: WidgetStats.memory, extra: WidgetStats.memoryText.split(" /")[0] + " GB"},
        {icon: "\u{f02ca}", name: "Disk", value: WidgetStats.disk, extra: ""}
    ].filter(meter => meter.value >= 0)

    Component.onCompleted: WidgetStats.users++
    Component.onDestruction: WidgetStats.users--

    Column {
        visible: body.look === "bars"
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 11 * body.u
        Repeater {
            model: body.look === "bars" ? body.meters.length : 0
            Item {
                id: meter
                required property int index
                readonly property var entry: body.meters[index] ?? ({})
                width: parent.width
                height: 35 * body.u
                NiraliaText {
                    id: icon
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30 * body.u
                    text: meter.entry.icon ?? ""
                    color: Theme.accent
                    font.pixelSize: body.px(22)
                }
                NiraliaText { anchors.left: icon.right; anchors.leftMargin: 8 * body.u; text: meter.entry.name ?? ""; font.pixelSize: body.px(14) }
                NiraliaText {
                    anchors.right: parent.right
                    text: (meter.entry.extra ? meter.entry.extra + " · " : "") + Math.round((meter.entry.value ?? 0) * 100) + "%"
                    color: Theme.muted
                    font.pixelSize: body.px(13)
                }
                Rectangle {
                    anchors { left: icon.right; leftMargin: 8 * body.u; right: parent.right; bottom: parent.bottom; bottomMargin: 4 * body.u }
                    height: Math.max(3, 5 * body.u)
                    radius: height / 2
                    color: Qt.alpha(Theme.line, .55)
                    Rectangle {
                        width: parent.width * Math.min(1, meter.entry.value ?? 0)
                        height: parent.height
                        radius: parent.radius
                        color: meter.entry.value > .85 ? Theme.danger : Theme.accent
                    }
                }
            }
        }
    }
    Row {
        visible: body.look === "rings"
        anchors.centerIn: parent
        spacing: 14 * body.u
        Repeater {
            model: body.look === "rings" ? body.meters.length : 0
            WidgetRing {
                id: ring
                required property int index
                readonly property var entry: body.meters[index] ?? ({})
                width: 64 * body.u
                height: width
                value: entry.value ?? 0
                color: value > .85 ? Theme.danger : Theme.accent
                Column {
                    anchors.centerIn: parent
                    spacing: -2 * body.u
                    NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: ring.entry.icon ?? ""; color: Theme.accent; font.pixelSize: body.px(18) }
                    NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(ring.value * 100) + "%"; font.pixelSize: body.px(12) }
                }
            }
        }
    }
    Item {
        visible: body.look === "graph"
        anchors.fill: parent
        component Trace: Shape {
            id: trace
            property var history: []
            property color tone: Theme.accent
            anchors { fill: parent; topMargin: 26 * body.u; bottomMargin: 24 * body.u }
            preferredRendererType: Shape.CurveRenderer
            readonly property var points: history.map((value, index) => Qt.point(width * (index + 40 - history.length) / 39, (height - 2) * (1 - value) + 1))
            ShapePath {
                strokeColor: trace.tone
                strokeWidth: 2
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                PathPolyline { path: trace.points }
            }
        }
        Row {
            spacing: 16 * body.u
            NiraliaText { text: "CPU " + Math.round(WidgetStats.cpu * 100) + "%"; color: Theme.accent; font.bold: true; font.pixelSize: body.px(14) }
            NiraliaText { text: "Memory " + Math.round(WidgetStats.memory * 100) + "%"; color: Theme.second; font.bold: true; font.pixelSize: body.px(14) }
        }
        Trace { history: body.look === "graph" ? WidgetStats.memoryHistory : []; tone: Theme.second }
        Trace { history: body.look === "graph" ? WidgetStats.cpuHistory : [] }
        NiraliaText {
            anchors.bottom: parent.bottom
            text: "\u{f0045} " + WidgetStats.rate(WidgetStats.download) + "   \u{f005d} " + WidgetStats.rate(WidgetStats.upload)
            color: Theme.muted
            font.pixelSize: body.px(13)
        }
    }
}
