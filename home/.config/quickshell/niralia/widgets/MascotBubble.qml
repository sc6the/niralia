pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import ".."

// What a mascot says: the answer to a click, or else the newest notification.
Item {
    id: bubble
    required property var host
    readonly property var note: host.speaker ? Notifications.popups[0] ?? null : null
    readonly property var speaker: host.teller ?? (note ? host.speaker : null)
    readonly property bool wanted: speaker !== null && (host.teller !== null || note !== null)
    // Kept while the bubble fades out.
    property var shown: null
    readonly property var message: host.teller ? answer : note ? {
        key: note.key, icon: "", picture: Notifications.picture(note), title: note.summary, body: note.body, critical: note.critical,
        more: Notifications.popups.length - 1,
        buttons: note.key in Notifications.live ? note.actions.filter(action => action.id !== "default" && action.text) : []
    } : null
    onMessageChanged: if (message) shown = message
    Component.onCompleted: if (message) shown = message

    // The mascot's place, kept for the same reason.
    property var spot: ({x: 0, y: 0, w: 0, h: 0})
    readonly property var place: speaker ? WidgetStore.cells(speaker) : null
    onPlaceChanged: if (place) spot = place
    readonly property int step: WidgetStore.step
    readonly property real mascotTop: host.inset + spot.y * step
    readonly property real mascotMiddle: host.inset + (spot.x + spot.w / 2) * step
    readonly property real mascotBottom: host.inset + (spot.y + spot.h) * step
    readonly property int tail: 11
    readonly property bool above: mascotTop - height - tail >= 4

    width: Math.min(330, Math.max(64, contents.implicitWidth + 28))
    height: contents.implicitHeight + 22
    x: Math.round(Math.max(8, Math.min(parent.width - width - 8, mascotMiddle - width / 2)))
    y: Math.round(above ? mascotTop - height - tail : Math.min(parent.height - height - 4, mascotBottom + tail))
    transformOrigin: above ? Item.Bottom : Item.Top
    opacity: wanted ? 1 : 0
    scale: .9 + .1 * opacity
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.time(170); easing.type: Easing.OutQuad } }

    // The answers.
    readonly property var asked: host.teller
    readonly property string topic: asked ? String(WidgetStore.option(asked, "topic")) : ""
    readonly property string city: topic !== "weather" ? "" : String(WidgetStore.option(asked, "city")
        || WidgetStore.widgets.find(widget => widget.type === "weather" && widget.config?.city)?.config.city || "")
    onCityChanged: WidgetWeather.refresh(city, false)
    readonly property bool measuring: ["cpu", "gpu", "ram"].includes(topic)
    onMeasuringChanged: WidgetStats.users += measuring ? 1 : -1
    Component.onDestruction: if (measuring) WidgetStats.users--
    SystemClock { id: clock; enabled: bubble.topic === "time"; precision: SystemClock.Minutes }
    readonly property var answer: {
        const say = (icon, title, body) => ({key: -1, icon: icon, picture: "", title: title, body: body ?? "", critical: false, more: 0, buttons: []});
        const percent = value => Math.round(value * 100) + "%";
        switch (topic) {
        case "weather": {
            const report = WidgetWeather.reports[city];
            if (!city) return say("\u{f0595}", "Which city?", "Set one in the widget editor.");
            if (!report?.now) return say("\u{f0595}", report?.error ?? "Looking outside…");
            return say(report.now.icon, report.temperature + "°, " + report.now.name.toLowerCase(),
                       report.place + ", " + report.days[0].low + "° to " + report.days[0].high + "° today");
        }
        case "ram": return say("\u{f035b}", WidgetStats.memoryText ? "RAM " + percent(WidgetStats.memory) : "Counting…", WidgetStats.memoryText);
        case "gpu": return WidgetStats.gpuPath ? say("\u{f08ae}", WidgetStats.gpu < 0 ? "Counting…" : "GPU " + percent(WidgetStats.gpu))
                                               : say("\u{f08ae}", "I cannot read this GPU");
        case "cpu": return say("\u{f061a}", WidgetStats.cpuReady ? "CPU " + percent(WidgetStats.cpu) : "Counting…",
                               WidgetStats.cpuReady && WidgetStats.temperature ? WidgetStats.temperature + "°C" : "");
        case "song": return WidgetPlayer.title && WidgetPlayer.playing ? say("\u{f075a}", WidgetPlayer.title, WidgetPlayer.artist)
                                                                      : say("\u{f075b}", "Nothing is playing");
        default: return say("\u{f0150}", Qt.formatDateTime(clock.date, Settings.get("bar.clock24") ? "HH:mm" : "h:mm ap"),
                            Qt.formatDateTime(clock.date, "dddd, d MMMM"));
        }
    }

    HoverHandler { id: hover }
    // Each notification gets its full time once it is its turn.
    Timer {
        id: reading
        readonly property int key: bubble.host.teller ? -1 : bubble.note?.key ?? -1
        readonly property int duration: bubble.note?.duration ?? 0
        interval: Math.max(1, duration)
        running: key >= 0 && duration > 0 && !hover.hovered
        onKeyChanged: if (running) restart()
        onTriggered: Notifications.hide(key)
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            const note = bubble.note;
            if (bubble.host.teller)
                bubble.host.telling = "";
            else if (note && mouse.button === Qt.LeftButton && note.key in Notifications.live && note.actions.some(action => action.id === "default"))
                Notifications.invoke(note.key, "default");
            else if (note)
                Notifications.hide(note.key);
        }
    }

    Item {
        anchors { fill: parent; margins: -30 }
        z: -1
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: Theme.shadow("notifications")
            shadowColor: "black"
            shadowOpacity: .5
            shadowBlur: .6
            shadowVerticalOffset: 4
        }
        Rectangle {
            id: back
            anchors { fill: parent; margins: 30 }
            radius: Math.min(Theme.radius("notifications"), height / 2)
            color: Theme.paper
        }
        Shape {
            preferredRendererType: Shape.CurveRenderer
            // Points at the mascot, but stays on the straight part of the edge.
            x: back.x + Math.max(back.radius + 9, Math.min(back.width - back.radius - 9, bubble.mascotMiddle - bubble.x))
            y: bubble.above ? back.y + back.height - 1 : back.y + 1
            ShapePath {
                fillColor: back.color
                strokeWidth: -1
                startX: -9
                PathLine { x: 9; y: 0 }
                PathLine { x: 2; y: bubble.above ? bubble.tail : -bubble.tail }
                PathLine { x: -9; y: 0 }
            }
        }
    }

    RowLayout {
        id: contents
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
        spacing: 11
        NiraliaText {
            visible: !!text
            Layout.alignment: Qt.AlignVCenter
            text: bubble.shown?.icon ?? ""
            color: Theme.accent
            font.pixelSize: 26
        }
        Image {
            visible: status === Image.Ready
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            sourceSize: Qt.size(68, 68)
            source: bubble.shown?.picture ?? ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                NiraliaText {
                    Layout.fillWidth: true
                    text: bubble.shown?.title ?? ""
                    font.bold: true
                    font.pixelSize: 14
                    color: bubble.shown?.critical ? Theme.danger : Theme.ink
                    elide: Text.ElideRight
                }
                NiraliaText {
                    visible: (bubble.shown?.more ?? 0) > 0
                    text: "+" + (bubble.shown?.more ?? 0)
                    font.pixelSize: 12
                    color: Theme.muted
                    Accessible.name: text + " more notifications"
                }
            }
            NiraliaText {
                Layout.fillWidth: true
                visible: !!text
                text: bubble.shown?.body ?? ""
                // A track title is not markup.
                textFormat: bubble.shown?.key === -1 ? Text.PlainText : Text.StyledText
                font.pixelSize: 13
                color: Theme.muted
                linkColor: Theme.accent
                wrapMode: Text.Wrap
                maximumLineCount: 5
                elide: Text.ElideRight
                onLinkActivated: link => Qt.openUrlExternally(link)
            }
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 3
                visible: (bubble.shown?.buttons.length ?? 0) > 0
                spacing: 6
                Repeater {
                    model: bubble.shown?.buttons ?? []
                    NiraliaButton {
                        required property var modelData
                        text: modelData.text
                        font.pixelSize: 13
                        padding: 5
                        selected: true
                        onClicked: Notifications.invoke(bubble.shown.key, modelData.id)
                    }
                }
            }
        }
    }
}
