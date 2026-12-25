import QtQuick
import QtQuick.Controls
import ".."

TextField {
    color: Theme.ink
    placeholderTextColor: Theme.muted
    selectionColor: Theme.accent
    selectedTextColor: Theme.paper
    selectByMouse: true
    font.family: Theme.family
    font.pixelSize: 14
    leftPadding: 9
    rightPadding: 9
    background: Highlight { active: true }
}
