import QtQuick
import QtQuick.Shapes

// A squircle filling the item: straight sides joined by cubic corners whose
// handle is `handle` x the radius (0.5523 draws a circle, higher is fuller).
// Same path as macdialog's Plate.qml, seam at mid-top, clockwise.
Shape {
    id: shape

    property real radius: 16
    property real handle: 0.757
    property color fillColor: "transparent"
    property color strokeColor: "transparent"
    property real strokeWidth: 0
    property var strokeGradient: null

    // Clamped so the cubic never self-intersects on a short item.
    readonly property real r: Math.max(0, Math.min(radius, width / 2, height / 2))
    readonly property real k: handle * r

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: shape.fillColor
        strokeColor: shape.strokeColor
        strokeWidth: shape.strokeWidth
        strokeGradient: shape.strokeGradient
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.RoundCap

        startX: shape.width / 2; startY: 0
        PathLine { x: shape.width - shape.r; y: 0 }
        PathCubic {
            control1X: shape.width - shape.r + shape.k; control1Y: 0
            control2X: shape.width; control2Y: shape.r - shape.k
            x: shape.width; y: shape.r
        }
        PathLine { x: shape.width; y: shape.height - shape.r }
        PathCubic {
            control1X: shape.width; control1Y: shape.height - shape.r + shape.k
            control2X: shape.width - shape.r + shape.k; control2Y: shape.height
            x: shape.width - shape.r; y: shape.height
        }
        PathLine { x: shape.r; y: shape.height }
        PathCubic {
            control1X: shape.r - shape.k; control1Y: shape.height
            control2X: 0; control2Y: shape.height - shape.r + shape.k
            x: 0; y: shape.height - shape.r
        }
        PathLine { x: 0; y: shape.r }
        PathCubic {
            control1X: 0; control1Y: shape.r - shape.k
            control2X: shape.r - shape.k; control2Y: 0
            x: shape.r; y: 0
        }
        PathLine { x: shape.width / 2; y: 0 }
    }
}
