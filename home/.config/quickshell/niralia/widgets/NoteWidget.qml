import QtQuick
import QtQuick.Controls
import ".."

WidgetBody {
    id: body
    designWidth: look === "large" ? 380 : 196
    designHeight: look === "large" ? 100 : 160
    wantsKeyboard: true
    function keep(): void {
        if (frame && frame.widget && note.text !== (option("text") ?? ""))
            save("text", note.text);
    }
    onFrameChanged: note.text = option("text") ?? ""
    Component.onDestruction: keep()
    Timer { id: pause; interval: 600; onTriggered: body.keep() }

    ScrollView {
        anchors.fill: parent
        TextArea {
            id: note
            placeholderText: "Write something"
            wrapMode: TextArea.Wrap
            color: body.look === "large" ? Theme.accent : Theme.ink
            placeholderTextColor: Theme.muted
            selectionColor: Theme.accent
            selectedTextColor: Theme.paper
            font.family: Theme.family
            font.bold: body.look === "large"
            font.pixelSize: body.px(body.look === "large" ? 34 : 15)
            padding: 0
            background: null
            onTextChanged: if (activeFocus) pause.restart()
            onActiveFocusChanged: if (!activeFocus) body.keep()
        }
    }
}
