import QtQuick
import QtQuick.Shapes
import qs.services

// Aro que rodea un hueco rectangular de esquinas redondeadas.
Item {
    id: root

    property real insetL: Settings.frame
    property real insetT: Settings.frame
    property real insetR: Settings.frame
    property real insetB: Settings.frame
    readonly property real radius: HyprGaps.rounding + HyprGaps.top - Settings.frame

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "#1a1b26"
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                path: {
                    const w = root.width, h = root.height;
                    const x = root.insetL, y = root.insetT, r = root.radius;
                    const x2 = w - root.insetR, y2 = h - root.insetB;
                    return `M0,0 H${w} V${h} H0 Z `
                        + `M${x + r},${y} H${x2 - r} A${r},${r} 0 0 1 ${x2},${y + r} V${y2 - r} `
                        + `A${r},${r} 0 0 1 ${x2 - r},${y2} H${x + r} A${r},${r} 0 0 1 ${x},${y2 - r} `
                        + `V${y + r} A${r},${r} 0 0 1 ${x + r},${y} Z`;
                }
            }
        }
    }
}
