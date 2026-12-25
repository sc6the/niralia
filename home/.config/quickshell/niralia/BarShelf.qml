pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland

// The panel beside the bar while its layout is edited: hidden elements wait here.
MenuPopup {
    id: shelf
    required property var bar
    dense: true
    panelWidth: 520
    panelHeight: contents.implicitHeight + 28
    WlrLayershell.namespace: "niralia-dock"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: shelf.bar.finishEditing()
        ColumnLayout {
            id: contents
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 10
            RowLayout {
                ConsoleHeading { Layout.fillWidth: true; title: "BAR LAYOUT" }
                NiraliaButton { text: "Reset"; font.pixelSize: 14; onClicked: shelf.bar.resetLayout() }
                NiraliaButton { text: "Done"; font.pixelSize: 14; selected: true; onClicked: shelf.bar.finishEditing() }
            }
            NiraliaText {
                Layout.fillWidth: true
                text: "Drag elements along the bar. Drop them here to hide them."
                wrapMode: Text.Wrap
                font.pixelSize: 13
                color: Theme.muted
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(52, chips.implicitHeight + 16)
                radius: Theme.cornerRadius
                color: Qt.alpha(Theme.wash, shelf.bar.dropHidden ? .9 : .4)
                border.color: shelf.bar.dropHidden ? Theme.accent : "transparent"
                NiraliaText {
                    anchors.centerIn: parent
                    visible: !chips.children.some(child => child.chip && child.visible)
                    text: "Nothing hidden"
                    font.pixelSize: 13
                    color: Theme.muted
                }
                Flow {
                    id: chips
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                    spacing: 6
                    Repeater {
                        // From the saved layout, so a chip survives being dragged.
                        model: shelf.bar.elements.hidden(shelf.bar.elements.layout)
                        Rectangle {
                            id: chip
                            required property var modelData
                            readonly property bool chip: true
                            width: label.implicitWidth + 22
                            height: 34
                            radius: Theme.cornerRadius
                            color: Qt.rgba(0, 0, 0, grab.containsMouse ? .3 : .18)
                            opacity: shelf.bar.dragKey === modelData.key ? .35 : 1
                            NiraliaText {
                                id: label
                                anchors.centerIn: parent
                                text: chip.modelData.icon + "  " + chip.modelData.name
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: grab
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: Qt.OpenHandCursor
                                property point start
                                property bool moved: false
                                Accessible.role: Accessible.Button
                                Accessible.name: "Show " + chip.modelData.name
                                onPressed: mouse => { start = Qt.point(mouse.x, mouse.y); moved = false; }
                                onPositionChanged: mouse => {
                                    if (!pressed || !moved && Math.hypot(mouse.x - start.x, mouse.y - start.y) < 6)
                                        return;
                                    moved = true;
                                    shelf.bar.dragFromShelf(chip.modelData.key, mapToItem(null, mouse.x, mouse.y), shelf);
                                }
                                onReleased: moved ? shelf.bar.drop() : shelf.bar.add(chip.modelData.key)
                                onCanceled: shelf.bar.cancelDrag()
                            }
                        }
                    }
                }
            }
        }
    }
}
