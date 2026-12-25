import QtQuick
import QtQuick.Shapes
import ".."

// The shape behind a widget.
Item {
    id: card
    // "synced" looks like the rest of the shell.
    property string shape: "synced"
    property real strength: Settings.part("widgets", "opacity") / 100
    readonly property color fill: Qt.alpha(Theme.paper, strength)
    readonly property real corner: shape === "synced" ? Theme.radius("widgets") : shape === "rounded" ? 8 : shape === "pill" ? Math.min(width, height) / 2
                                   : Math.min(26, Math.min(width, height) / 3)

    Rectangle {
        anchors.fill: parent
        visible: !["cookie", "shadow", "bare"].includes(card.shape)
        color: card.shape === "outline" ? "transparent" : card.fill
        border.width: card.shape === "outline" ? 2 : 0
        border.color: Qt.alpha(Theme.accent, card.strength)
        radius: card.corner
        topRightRadius: card.shape === "leaf" ? 4 : card.corner
        bottomLeftRadius: card.shape === "leaf" ? 4 : card.corner
        topLeftRadius: card.shape === "leaf" ? card.corner * 1.6 : card.corner
        bottomRightRadius: card.shape === "leaf" ? card.corner * 1.6 : card.corner
    }
    Loader {
        anchors.fill: parent
        active: card.shape === "cookie"
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: card.fill
                strokeWidth: -1
                PathPolyline {
                    path: {
                        const points = [], count = 216, w = card.width / 2, h = card.height / 2;
                        for (let i = 0; i <= count; i++) {
                            const angle = i / count * Math.PI * 2, reach = .955 + .045 * Math.cos(angle * 12);
                            points.push(Qt.point(w + w * reach * Math.sin(angle), h - h * reach * Math.cos(angle)));
                        }
                        return points;
                    }
                }
            }
        }
    }
}
