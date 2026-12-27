import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

// Marco que rodea el área de ventanas; en la pantalla de la barra, la barra hace de borde superior.
PanelWindow {
    id: root

    // Lado donde está la barra (vacío si esta pantalla no la tiene) y lo que ocupa.
    property string side: ""
    property int size: 0
    readonly property int edge: Settings.frame
    readonly property int radius: HyprGaps.rounding + HyprGaps.top - edge

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Bajo las ventanas y a pantalla completa: no hace falta máscara ni reservar espacio, y la barra queda por encima.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-frame"

    // El borde del lado de la barra crece y mengua con ella cuando se esconde, para que se vayan a la vez.
    readonly property real bar: edge + (size - edge) * (1 - Settings.barHidden)
    readonly property real insetL: side === "left" ? bar : edge
    readonly property real insetT: side === "top" ? bar : edge
    readonly property real insetR: side === "right" ? bar : edge
    readonly property real insetB: side === "bottom" ? bar : edge

    Item {
        id: hole

        x: root.insetL
        y: root.insetT
        width: root.width - root.insetL - root.insetR
        height: root.height - root.insetT - root.insetB
    }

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
                    const x = hole.x, y = hole.y, r = root.radius;
                    const x2 = x + hole.width, y2 = y + hole.height;
                    return `M0,0 H${w} V${h} H0 Z `
                        + `M${x + r},${y} H${x2 - r} A${r},${r} 0 0 1 ${x2},${y + r} V${y2 - r} `
                        + `A${r},${r} 0 0 1 ${x2 - r},${y2} H${x + r} A${r},${r} 0 0 1 ${x},${y2 - r} `
                        + `V${y + r} A${r},${r} 0 0 1 ${x + r},${y} Z`;
                }
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(1, 1, 1, 0.14)
            strokeWidth: 1

            PathSvg {
                path: {
                    const x = hole.x + 0.5, y = hole.y + 0.5, r = root.radius;
                    const x2 = hole.x + hole.width - 0.5, y2 = hole.y + hole.height - 0.5;
                    return `M${x + r},${y} H${x2 - r} A${r},${r} 0 0 1 ${x2},${y + r} V${y2 - r} `
                        + `A${r},${r} 0 0 1 ${x2 - r},${y2} H${x + r} A${r},${r} 0 0 1 ${x},${y2 - r} `
                        + `V${y + r} A${r},${r} 0 0 1 ${x + r},${y} Z`;
                }
            }
        }
    }
}
