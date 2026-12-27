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
    property color color: "#1a1b26"
    // Línea fina que sigue el contorno del panel y continúa la del marco.
    property color outline: Qt.rgba(1, 1, 1, 0.14)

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
        const r = radius, k = depth - ring, s = sideRing;
        const start = flushStart ? `M${pt(s, 0)} L${pt(s + r, 0)} ${arc(r, 1, s, -r)} Z`
            : `M${pt(0, k)} L${pt(-r, k)} ${arc(r, 0, 0, k - r)} Z`;
        const end = flushEnd ? `M${pt(along - s, 0)} L${pt(along - s - r, 0)} ${arc(r, 0, along - s, -r)} Z`
            : `M${pt(along, k)} L${pt(along + r, k)} ${arc(r, 1, along, k - r)} Z`;
        return start + " " + end;
    }

    function outlinePath() {
        const r = radius;
        // El trazo del marco queda medio píxel dentro del hueco: el contorno arranca a esa altura para empalmar sin corte.
        const b = depth - ring - 0.5, e = sideRing + 0.5;
        const start = flushStart ? `M${pt(e, -r)} ${arc(r, 0, e + r, 0)}`
            : `M${pt(-r, b)} ${arc(r, 0, 0, b - r)} L${pt(0, r)} ${arc(r, 1, r, 0)}`;
        const end = flushEnd ? `L${pt(along - e - r, 0)} ${arc(r, 0, along - e, -r)}`
            : `L${pt(along - r, 0)} ${arc(r, 1, along, r)} L${pt(along, b - r)} ${arc(r, 0, along + r, b)}`;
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

    ShapePath {
        fillColor: "transparent"
        strokeColor: root.outline
        strokeWidth: 1

        PathSvg { path: root.outlinePath() }
    }
}
