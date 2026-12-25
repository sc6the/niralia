import QtQuick
import QtQuick.Shapes
import ".."

Item {
    id: ring
    property real value: 0
    property real thickness: Math.max(3, width / 12)
    property color color: Theme.accent
    property real start: -90
    property real sweep: 360

    component Arc: Shape {
        id: arc
        property real amount: 1
        property color tone: Qt.alpha(Theme.line, .55)
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: arc.tone
            strokeWidth: ring.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: Math.max(1, (Math.min(ring.width, ring.height) - ring.thickness) / 2)
                radiusY: radiusX
                startAngle: ring.start
                sweepAngle: ring.sweep * arc.amount
            }
        }
    }
    Arc {}
    Arc {
        visible: ring.value > .002
        amount: Math.min(1, Math.max(0, ring.value))
        tone: ring.color
    }
}
