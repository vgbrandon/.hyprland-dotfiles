import QtQuick
import QtQuick.Shapes

// Curvas cóncavas donde un panel pegado al borde se une al marco (o a la barra), para que parezcan una sola pieza.
// Va dentro del panel; side es el borde de la pantalla al que está pegado y ring lo que mide el aro en ese borde.
Shape {
    id: root

    property string side: "bottom"
    property real ring: 0
    property real radius: 10
    // Panel que llega hasta un marco lateral (inicio = izquierda o arriba): sin curva por ese lado y con otra en la unión con el marco.
    property bool flushStart: false
    property bool flushEnd: false
    property real sideRing: 0
    // Aro del extremo final si difiere del inicial (p. ej. la barra de un lado y el marco del otro).
    property real endSideRing: sideRing
    property color color: "#1a1b26"

    readonly property bool flip: side === "top" || side === "right"
    readonly property real along: side === "left" || side === "right" ? height : width
    readonly property real depth: side === "left" || side === "right" ? width : height

    // Coordenadas con el panel pegado abajo (u a lo largo, v desde su borde lejano) llevadas al borde que toque.
    function pt(u, v) {
        switch (side) {
        case "top": return `${u},${depth - v}`;
        case "left": return `${depth - v},${u}`;
        case "right": return `${v},${u}`;
        default: return `${u},${v}`;
        }
    }

    function arc(rad, sweep, u, v) {
        return `A${rad},${rad} 0 0 ${flip ? 1 - sweep : sweep} ${pt(u, v)}`;
    }

    function fillPath() {
        const r = radius, k = depth - ring, s = sideRing, e = endSideRing;
        const start = flushStart ? `M${pt(s, 0)} L${pt(s + r, 0)} ${arc(r, 1, s, -r)} Z`
            : `M${pt(0, k)} L${pt(-r, k)} ${arc(r, 0, 0, k - r)} Z`;
        const end = flushEnd ? `M${pt(along - e, 0)} L${pt(along - e - r, 0)} ${arc(r, 0, along - e, -r)} Z`
            : `M${pt(along, k)} L${pt(along + r, k)} ${arc(r, 1, along, k - r)} Z`;
        return start + " " + end;
    }

    // Tamaño del panel; sin él, el de la forma depende de su propio trazado.
    width: parent.width
    height: parent.height
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: root.color
        strokeWidth: -1

        PathSvg { path: root.fillPath() }
    }
}
