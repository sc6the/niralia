pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: surface
    readonly property string place: Settings.get("notifications.position") ?? "top-right"
    readonly property bool atTop: place.startsWith("top")
    readonly property int pad: 24
    readonly property int gap: Settings.shared("gaps")
    readonly property int radius: Theme.radius("notifications")

    readonly property var popups: Notifications.spoken ? [] : Notifications.popups
    visible: popups.length > 0
    anchors { top: atTop; bottom: !atTop; left: place.endsWith("left"); right: place.endsWith("right") }
    // The surface is larger than the cards to leave room for their shadow.
    margins {
        top: gap - pad; bottom: gap - pad; left: gap - pad; right: gap - pad
    }
    implicitWidth: 356 + 2 * pad
    implicitHeight: Math.max(1, stack.implicitHeight + 2 * pad)
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niralia-notifications"
    color: "transparent"
    mask: Region { item: stack }
    BackgroundEffect.blurRegion: Theme.blur("notifications") ? blurred : null
    Region { id: blurred; regions: regions.instances }
    Variants {
        id: regions
        model: [...Array(cards.count).keys()]
        delegate: Region {
            required property int modelData
            item: cards.itemAt(modelData)
            radius: surface.radius
        }
    }

    Column {
        id: stack
        x: surface.pad
        y: surface.pad
        width: 356
        spacing: 8

        Repeater {
            id: cards
            model: ScriptModel { values: surface.popups; objectProp: "key" }
            Item {
                id: card
                required property var modelData
                readonly property bool answerable: modelData.key in Notifications.live
                readonly property string picture: Notifications.picture(modelData)
                readonly property var buttons: modelData.actions.filter(action => action.id !== "default" && action.text)
                width: stack.width
                height: contents.implicitHeight + 24
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Theme.time(170) } }

                Item {
                    id: shade
                    anchors { fill: parent; margins: -surface.pad }
                    layer.enabled: true
                    visible: false
                    RectangularShadow {
                        anchors { fill: parent; margins: surface.pad }
                        radius: surface.radius
                        offset.y: 5
                        blur: 20
                        color: Qt.rgba(0, 0, 0, Theme.shadow("notifications") ? .5 : 0)
                    }
                }
                Item {
                    id: hole
                    anchors.fill: shade
                    layer.enabled: true
                    visible: false
                    Rectangle { anchors { fill: parent; margins: surface.pad } radius: surface.radius }
                }
                MultiEffect {
                    anchors.fill: shade
                    source: shade
                    autoPaddingEnabled: false
                    maskEnabled: true
                    maskInverted: true
                    maskSource: hole
                    maskThresholdMin: .5
                    maskSpreadAtMin: 1
                }
                Rectangle {
                    anchors.fill: parent
                    radius: surface.radius
                    color: Theme.panel("notifications")
                    border.width: card.modelData.critical ? 1 : 0
                    border.color: Theme.danger
                }

                HoverHandler { id: hover }
                Timer {
                    interval: Math.max(1, card.modelData.duration)
                    running: card.modelData.duration > 0 && !hover.hovered
                    onTriggered: Notifications.hide(card.modelData.key)
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => {
                        const key = card.modelData.key;
                        if (mouse.button === Qt.LeftButton && card.answerable && card.modelData.actions.some(action => action.id === "default"))
                            Notifications.invoke(key, "default");
                        else
                            Notifications.hide(key);
                    }
                }

                RowLayout {
                    id: contents
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 14 }
                    spacing: 12
                    Image {
                        visible: status === Image.Ready
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        sourceSize: Qt.size(68, 68)
                        source: card.picture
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
                                text: card.modelData.summary
                                font.bold: true
                                font.pixelSize: 14
                                color: card.modelData.critical ? Theme.danger : Theme.ink
                                elide: Text.ElideRight
                            }
                            NiraliaButton {
                                text: "×"
                                font.pixelSize: 14
                                padding: 0
                                horizontalPadding: 5
                                opacity: hover.hovered ? 1 : 0
                                Accessible.name: "Remove notification"
                                onClicked: Notifications.remove(card.modelData.key)
                            }
                        }
                        NiraliaText {
                            Layout.fillWidth: true
                            visible: !!text
                            text: card.modelData.body
                            textFormat: Text.StyledText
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
                            visible: card.answerable && card.buttons.length > 0
                            spacing: 6
                            Repeater {
                                model: card.buttons
                                NiraliaButton {
                                    required property var modelData
                                    text: modelData.text
                                    font.pixelSize: 13
                                    padding: 5
                                    selected: true
                                    onClicked: Notifications.invoke(card.modelData.key, modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
