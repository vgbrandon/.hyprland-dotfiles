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
    // Línea fina que sigue el contorno del panel y continúa la del marco.
    property color outline: Qt.rgba(1, 1, 1, 0.14)

    // El contorno se calcula con el panel pegado abajo y se lleva al borde que toque.
    function outlinePath() {
        const r = radius, w = width, h = height;
        const flip = side === "top" || side === "right";
        const along = side === "left" || side === "right" ? h : w;
        const depth = side === "left" || side === "right" ? w : h;
        // El trazo del marco queda medio píxel dentro del hueco: el contorno arranca a esa altura para empalmar sin corte.
        const b = depth - ring - 0.5;
        const pt = (u, v) => {
            switch (side) {
            case "top": return `${u},${depth - v}`;
            case "left": return `${depth - v},${u}`;
            case "right": return `${v},${u}`;
            default: return `${u},${v}`;
            }
        };
        const arc = (rad, sweep, u, v) => `A${rad},${rad} 0 0 ${flip ? 1 - sweep : sweep} ${pt(u, v)}`;
        return `M${pt(-r, b)} ${arc(r, 0, 0, b - r)} L${pt(0, r)} ${arc(r, 1, r, 0)} L${pt(along - r, 0)} ${arc(r, 1, along, r)} L${pt(along, b - r)} ${arc(r, 0, along + r, b)}`;
    }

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

    ShapePath {
        fillColor: "transparent"
        strokeColor: root.outline
        strokeWidth: 1

        PathSvg { path: root.outlinePath() }
    }
}
