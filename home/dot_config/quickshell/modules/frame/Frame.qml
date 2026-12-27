import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

// Marco que rodea el área de ventanas; en la pantalla de la barra, la barra hace de borde superior.
PanelWindow {
    id: root

    // Alto que ya ocupa la barra por arriba.
    property int top: 0
    readonly property int edge: Settings.frame
    readonly property int radius: HyprGaps.rounding + HyprGaps.top - edge
    readonly property int innerTop: top > 0 ? 0 : edge

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins.top: top
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-frame"

    // Solo el aro recibe el puntero; el hueco deja pasar los clics a las ventanas.
    mask: Region {
        item: hole
        intersection: Intersection.Xor
    }

    Item {
        id: hole

        x: root.edge
        y: root.innerTop
        width: root.width - 2 * root.edge
        height: root.height - root.innerTop - root.edge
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
