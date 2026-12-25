pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import ".."

// Any picture or animation: PNG, JPEG, WebP, SVG, GIF, animated WebP and animated PNG, with transparency.
WidgetBody {
    id: body
    readonly property string path: String(option("path") ?? "").replace(/^~(?=\/)/, Theme.home)
    readonly property bool whole: look === "free"
    readonly property bool failed: picture.status === Image.Error
    property string playable: ""

    onPathChanged: {
        playable = "";
        if (path)
            finder.exec(["sh", Quickshell.shellPath("widgets/playable.sh"), path]);
    }
    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: body.playable = text.trim() }
    }

    AnimatedImage {
        id: picture
        anchors.fill: parent
        source: body.playable ? "file://" + body.playable.split("/").map(encodeURIComponent).join("/") : ""
        // Frames are read again on every round instead of all being kept in memory.
        cache: false
        fillMode: body.whole ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        smooth: !body.option("sharp")
        mirror: !!body.option("mirror")
        speed: (Number(body.option("speed")) || 100) / 100
        opacity: (Number(body.option("strength")) || 100) / 100
        visible: body.whole
    }
    Item {
        id: mask
        anchors.fill: parent
        layer.enabled: !body.whole
        visible: false
        Rectangle {
            anchors.centerIn: parent
            width: body.look === "round" ? Math.min(body.width, body.height) : body.width
            height: body.look === "round" ? width : body.height
            radius: body.look === "round" ? width / 2 : 22
        }
    }
    MultiEffect {
        anchors.fill: parent
        visible: !body.whole && picture.status === Image.Ready
        source: body.whole ? null : picture
        opacity: picture.opacity
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: .5
        maskSpreadAtMin: 1
    }

    NiraliaButton {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width)
        visible: !body.path || body.failed
        text: body.failed ? "Cannot open this picture" : "\u{f02e9}  Choose a picture"
        font.pixelSize: 14
        background: Rectangle { radius: Theme.panelRadius; color: Qt.alpha(Theme.paper, .8) }
        onClicked: body.frame.host.pickPicture(body.frame.widgetId, "path")
    }
}
