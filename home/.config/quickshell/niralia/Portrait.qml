import QtQuick
import Quickshell.Widgets

// The profile picture, or the mascot when there is none.
ClippingRectangle {
    id: portrait
    property string mascotId: "cat"
    readonly property alias found: picture.found
    radius: Math.min(width / 2, Theme.panelRadius * 14)
    color: Qt.alpha(Theme.wash, .6)
    Image {
        id: picture
        readonly property bool found: status === Image.Ready
        anchors.fill: parent
        // The number changes with the file, so that the old picture is not shown from the cache.
        source: "file://" + Settings.home + "/.face#" + Settings.faceVersion
        sourceSize: Qt.size(256, 256)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    DockMascot {
        anchors.centerIn: parent
        visible: picture.status === Image.Error
        animate: false
        charging: false
        lowBattery: false
        mascotId: portrait.mascotId
    }
}
