import QtQuick
import QtQuick.Controls
import ".."

Switch {
    id: control
    implicitWidth: 44
    implicitHeight: 24
    padding: 0
    indicator: Rectangle {
        width: 44
        height: 24
        radius: Math.min(height / 2, Theme.cornerRadius + 4)
        color: control.checked ? Theme.accent : Theme.wash
        opacity: control.enabled ? 1 : .5
        border.width: control.visualFocus ? 2 : 0
        border.color: Theme.ink
        Behavior on color { ColorAnimation { duration: Theme.time(130) } }
        Rectangle {
            x: control.checked ? parent.width - width - 4 : 4
            y: 4
            width: 16
            height: 16
            radius: Math.min(height / 2, Theme.cornerRadius)
            color: control.checked ? Theme.paper : Theme.muted
            Behavior on x { NumberAnimation { duration: Theme.time(130); easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Item {}
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
