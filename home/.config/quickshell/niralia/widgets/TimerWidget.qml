import QtQuick
import ".."

// The end time is saved, so the timer keeps running while covered. WidgetStore rings it.
WidgetBody {
    id: body
    readonly property int total: (Number(option("minutes")) || 25) * 60000
    readonly property real ends: frame?.widget?.config?.ends ?? 0
    readonly property real rest: frame?.widget?.config?.left ?? 0
    property real now: Date.now()
    readonly property real remaining: ends ? Math.max(0, ends - now) : rest || total
    readonly property string digits: {
        const seconds = Math.ceil(remaining / 1000);
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }
    designWidth: look === "ring" ? 160 : 230
    designHeight: look === "ring" ? 160 : 76

    function set(end: real, remains: real): void {
        now = Date.now();
        WidgetStore.change(frame.widgetId, {config: Object.assign({}, frame.widget.config ?? {}, {ends: end, left: remains})});
    }
    function toggle(): void { ends ? set(0, remaining) : set(Date.now() + remaining, 0); }
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: body.ends > 0; onTriggered: body.now = Date.now() }

    component Press: NiraliaButton {
        id: press
        contentItem: NiraliaText { text: press.text; font: press.font; color: press.enabled ? Theme.ink : Theme.muted; horizontalAlignment: Text.AlignHCenter }
        font.pixelSize: body.px(20)
        padding: 5 * body.u
        horizontalPadding: 9 * body.u
    }
    component Buttons: Row {
        Press { text: body.ends ? "\u{f03e4}" : "\u{f040a}"; Accessible.name: body.ends ? "Pause timer" : "Start timer"; onClicked: body.toggle() }
        Press { text: "\u{f0709}"; Accessible.name: "Reset timer"; onClicked: body.set(0, 0) }
    }
    WidgetRing {
        visible: body.look === "ring"
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        thickness: 8 * body.u
        value: body.remaining / body.total
        Column {
            anchors.centerIn: parent
            NiraliaText { anchors.horizontalCenter: parent.horizontalCenter; text: body.digits; font.bold: true; font.pixelSize: body.px(32) }
            Buttons { anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
    Row {
        visible: body.look === "digits"
        anchors.centerIn: parent
        spacing: 12 * body.u
        NiraliaText { anchors.verticalCenter: parent.verticalCenter; text: body.digits; color: Theme.accent; font.bold: true; font.pixelSize: body.px(44) }
        Buttons { anchors.verticalCenter: parent.verticalCenter }
    }
}
