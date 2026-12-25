pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

MenuPopup {
    id: dock
    required property date now
    required property string barMenu
    required property string selectedMascot
    required property var mascotOptions
    required property string sleepingMascot
    required property bool triggerHovered
    readonly property alias player: dockPlayer.playingPlayer
    signal close()
    signal editWidgets()
    signal editBar()
    signal selectMascot(string name)
    property bool pinned: false
    property bool open: false
    // The picker shown under the clock: "mascot", "font" or none. One value, so opening one closes the other.
    property string picker: ""
    readonly property var pickerOptions: picker === "font" ? Theme.fontPacks : picker === "mascot" ? mascotOptions : []

    function dismiss(): void {
        pinned = false;
        open = false;
    }
    function toggle(): void {
        if (pinned) {
            dismiss();
        } else {
            if (barMenu) close();
            pinned = true;
            open = true;
            shortcutRepeater.itemAt(0)?.forceActiveFocus();
        }
    }

    function closePicker(): void {
        const button = picker === "font" ? fontButton : mascotButton;
        picker = "";
        if (pinned) button.forceActiveFocus();
    }

    readonly property bool requested: open && barMenu === ""
    shown: requested
    panelWidth: Math.min(660, (screen?.width ?? 684) - 48)
    panelHeight: dockContents.implicitHeight + 32
    WlrLayershell.namespace: "niralia-dock"
    WlrLayershell.keyboardFocus: pinned && requested ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    onVisibleChanged: if (!visible) picker = ""

    HoverHandler { id: dockHover }
    Timer {
        interval: 270
        running: dock.open && !dock.pinned && !dock.triggerHovered && !dockHover.hovered && !dockPlayer.choosingAudio
        onTriggered: dock.open = false
    }

    Item {
        anchors.fill: parent
        Keys.onEscapePressed: {
            if (dock.picker) {
                dock.closePicker();
            } else if (dock.pinned) {
                dock.toggle();
            }
        }
        ColumnLayout {
            id: dockContents
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 12
            Item {
                Layout.fillWidth: true
                implicitHeight: Math.max(dockClock.implicitHeight, mascotButton.implicitHeight)

                Row {
                    anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                    spacing: 14
                    NiraliaText {
                        id: dockClock
                        text: Qt.formatDateTime(dock.now, Settings.get("bar.clock24") ? "HH:mm" : "h:mm ap")
                        font.pixelSize: 32
                        font.bold: true
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        NiraliaText {
                            text: Qt.formatDateTime(dock.now, "dddd")
                            color: Theme.accent
                            font.pixelSize: 13
                            font.bold: true
                        }
                        NiraliaText {
                            text: Qt.formatDateTime(dock.now, "d MMMM")
                            color: Theme.muted
                            font.pixelSize: 13
                        }
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 5

                    NiraliaText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: dock.pinned
                        text: "󰐃"
                        color: Theme.muted
                        Accessible.name: "Dock pinned"
                    }
                    NiraliaButton {
                        text: "\u{f056e}"
                        hint: Accessible.name
                        Accessible.name: "Edit widgets"
                        onClicked: {
                            dock.dismiss();
                            dock.editWidgets();
                        }
                    }
                    NiraliaButton {
                        text: "\u{f10a9}"
                        hint: Accessible.name
                        Accessible.name: "Edit bar"
                        onClicked: {
                            dock.dismiss();
                            dock.editBar();
                        }
                    }
                    NiraliaButton {
                        id: fontButton
                        text: "Aa"
                        hint: Accessible.name
                        selected: dock.picker === "font"
                        Accessible.name: "Choose font"
                        onClicked: dock.picker = selected ? "" : "font"
                    }
                    NiraliaButton {
                        id: mascotButton
                        text: "󰄛"
                        hint: Accessible.name
                        selected: dock.picker === "mascot"
                        Accessible.name: "Choose dock mascot"
                        onClicked: dock.picker = selected ? "" : "mascot"
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                visible: dock.picker !== ""
                enabled: visible
                columns: dock.width < 550 ? 2 : 4
                uniformCellWidths: true
                columnSpacing: 7
                rowSpacing: 5
                // Resize the dock surface once per toggle. Fade only the picker.
                opacity: dock.picker ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.time(100); easing.type: Easing.OutQuad } }

                Repeater {
                    model: dock.pickerOptions
                    NiraliaButton {
                        id: choice
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 62
                        text: modelData.name
                        // Fonts have no face to draw.
                        readonly property bool isFont: !modelData.rest
                        readonly property string key: isFont ? modelData.name : modelData.key
                        selected: (isFont ? Theme.fontPack : dock.selectedMascot) === key
                        Accessible.checkable: true
                        Accessible.checked: choice.selected
                        onClicked: {
                            if (isFont) Quickshell.execDetached([Theme.cli, "font", key]);
                            else dock.selectMascot(key);
                            dock.closePicker();
                        }
                        contentItem: ColumnLayout {
                            spacing: 2
                            NiraliaText {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredHeight: 28
                                horizontalAlignment: Text.AlignHCenter
                                lineHeight: 0.8
                                text: choice.isFont ? "Aa"
                                      : (choice.modelData.ears ? choice.modelData.ears + "\n" : "") + choice.modelData.rest
                                font.family: choice.isFont ? choice.modelData.ui : Theme.family
                                font.pixelSize: choice.isFont ? 22 : 16
                                color: choice.selected ? Theme.accent : Theme.ink
                            }
                            NiraliaText {
                                Layout.alignment: Qt.AlignHCenter
                                text: choice.text
                                font.pixelSize: 11
                                color: Theme.muted
                            }
                        }
                    }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: dock.width < 400 ? 2 : 4
                uniformCellWidths: true
                columnSpacing: 8
                rowSpacing: 8
                Repeater {
                    id: shortcutRepeater
                    model: Settings.get("dock.shortcuts") ?? []
                    NiraliaButton {
                        id: shortcut
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.name
                        implicitHeight: 72
                        contentItem: Item {
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                NiraliaText {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: shortcut.modelData.icon
                                    color: Theme.accent
                                    font.pixelSize: 24
                                }
                                NiraliaText {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: shortcut.text
                                    font.pixelSize: 12
                                }
                            }
                        }
                        onClicked: {
                            dock.dismiss();
                            Settings.run(modelData.command);
                        }
                    }
                }
            }
            Rectangle {
                visible: Settings.get("dock.media") !== false
                Layout.fillWidth: true
                implicitHeight: dockPlayer.implicitHeight + 20
                radius: Theme.cornerRadius
                color: Qt.alpha(Theme.wash, .5)
                border.width: 0
                DockMedia {
                    id: dockPlayer
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                    expanded: dock.requested
                    allowOpen: true
                    sleepingMascot: dock.sleepingMascot
                }
            }
        }
    }
}
