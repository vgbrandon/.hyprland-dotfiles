import QtQuick
import QtQuick.Shapes

// Curvas cóncavas donde un panel pegado al borde se une al marco (o a la barra), para que parezcan una sola pieza.
// Va dentro del panel; side es el borde de la pantalla al que está pegado y ring lo que mide el aro en ese borde.
Shape {
    id: root

    property string side: "bottom"
    property real ring: 0
    property real radius: 10
    property color color: "#1a1b26"

    // Tamaño del panel; sin él, el de la forma depende de su propio trazado.
    width: parent.width
    height: parent.height
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: root.color
        strokeWidth: -1

        PathSvg {
            path: {
                const r = root.radius, w = root.width, h = root.height, k = root.ring;
                switch (root.side) {
                case "bottom":
                    return `M0,${h - k} L${-r},${h - k} A${r},${r} 0 0 0 0,${h - k - r} Z M${w},${h - k} L${w + r},${h - k} A${r},${r} 0 0 1 ${w},${h - k - r} Z`;
                case "top":
                    return `M0,${k} L${-r},${k} A${r},${r} 0 0 1 0,${k + r} Z M${w},${k} L${w + r},${k} A${r},${r} 0 0 0 ${w},${k + r} Z`;
                case "left":
                    return `M${k},0 L${k},${-r} A${r},${r} 0 0 0 ${k + r},0 Z M${k},${h} L${k},${h + r} A${r},${r} 0 0 1 ${k + r},${h} Z`;
                default:
                    return `M${w - k},0 L${w - k},${-r} A${r},${r} 0 0 1 ${w - k - r},0 Z M${w - k},${h} L${w - k},${h + r} A${r},${r} 0 0 0 ${w - k - r},${h} Z`;
                }
            }
        }
    }
}
