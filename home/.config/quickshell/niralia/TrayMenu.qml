pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Wayland

MenuPopup {
    id: tray
    required property bool pinned
    property bool requested: false
    readonly property alias count: trayItems.count
    readonly property alias containsPointer: trayHover.hovered
    signal close()
    readonly property real collapsedWidth: Math.max(112, trayRow.implicitWidth + 24)
    shown: requested && trayItems.count > 0
    panelWidth: trayContext.active ? Math.max(264, collapsedWidth) : collapsedWidth
    panelHeight: trayContext.active ? 71 + trayContext.implicitHeight : 68
    WlrLayershell.namespace: "niralia-tray-menu"
    WlrLayershell.keyboardFocus: tray.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    onVisibleChanged: if (!visible) trayContext.dismiss()
    HoverHandler { id: trayHover }
    NiraliaText {
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 8 }
        color: Theme.accent
        font.bold: true
        text: "┌─ TRAY"
    }
    Row {
        id: trayRow
        anchors {
            top: parent.top
            right: parent.right
            topMargin: 27
            rightMargin: (tray.collapsedWidth - trayRow.implicitWidth) / 2
        }
        spacing: 6
        Repeater {
            id: trayItems
            model: SystemTray.items
            Item {
                id: trayItem
                required property var modelData
                width: 30
                height: 32
                Image { anchors.centerIn: parent; width: 21; height: 21; source: trayItem.modelData.icon; fillMode: Image.PreserveAspectFit }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        const item = trayItem.modelData;
                        if (mouse.button === Qt.MiddleButton) item.secondaryActivate();
                        else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            if (item.hasMenu) trayContext.showMenu(item.menu);
                        } else item.activate();
                    }
                    onWheel: wheel => {
                        const delta = wheel.angleDelta;
                        const horizontal = Math.abs(delta.x) > Math.abs(delta.y);
                        trayItem.modelData.scroll(horizontal ? delta.x : delta.y, horizontal);
                    }
                }
            }
        }
    }
    TrayContextMenu {
        id: trayContext
        anchors { top: trayRow.bottom; left: parent.left; right: parent.right; margins: 10; topMargin: 3 }
        onActionTriggered: tray.close()
    }
}
