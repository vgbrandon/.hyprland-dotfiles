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
    property real radius: HyprGaps.rounding + HyprGaps.top - Settings.frame
    // La barra pinta su propia franja: se deja fuera para que no importe cuál de las dos ventanas queda encima.
    property string barSide: ""
    property real barSize: 0

    function cut(name) {
        return barSide === name ? barSize : 0;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.background
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                path: {
                    const w = root.width, h = root.height;
                    const x = root.insetL, y = root.insetT, r = root.radius;
                    const x2 = w - root.insetR, y2 = h - root.insetB;
                    return `M${root.cut("left")},${root.cut("top")} H${w - root.cut("right")} V${h - root.cut("bottom")} H${root.cut("left")} Z `
                        + `M${x + r},${y} H${x2 - r} A${r},${r} 0 0 1 ${x2},${y + r} V${y2 - r} `
                        + `A${r},${r} 0 0 1 ${x2 - r},${y2} H${x + r} A${r},${r} 0 0 1 ${x},${y2 - r} `
                        + `V${y + r} A${r},${r} 0 0 1 ${x + r},${y} Z`;
                }
            }
        }
    }
}
