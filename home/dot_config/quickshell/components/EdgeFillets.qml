import QtQuick
import QtQuick.Shapes

// Curvas cóncavas donde un panel pegado al borde se une al marco (o a la barra), para que parezcan una sola pieza.
// Va dentro del panel; side es el borde de la pantalla al que está pegado y ring lo que mide el aro en ese borde.
Item {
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
    // Lo que el panel se ha desplazado hacia fuera del borde; por defecto, lo que sobresale de su contenedor.
    property real away: {
        const p = parent;
        if (!p || !p.parent)
            return 0;
        const out = side === "top" ? -p.y : side === "left" ? -p.x : side === "right" ? p.x + p.width - p.parent.width : p.y + p.height - p.parent.height;
        return Math.max(0, out);
    }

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
        // Las curvas con el marco se quedan en su sitio mientras el panel aún las toca; al llegar su punta salen con ella, recortadas por la línea del aro.
        const room = Math.max(0, depth - ring - 2 * radius), held = Math.min(away, room);
        const r = radius, k = depth - ring - held, s = sideRing, e = endSideRing;
        const start = flushStart ? `M${pt(s, 0)} L${pt(s + r, 0)} ${arc(r, 1, s, -r)} Z`
            : `M${pt(0, k)} L${pt(-r, k)} ${arc(r, 0, 0, k - r)} Z`;
        const end = flushEnd ? `M${pt(along - e, 0)} L${pt(along - e - r, 0)} ${arc(r, 0, along - e, -r)} Z`
            : `M${pt(along, k)} L${pt(along + r, k)} ${arc(r, 1, along, k - r)} Z`;
        return start + " " + end;
    }

    // Tamaño del panel; sin él, el de la forma depende de su propio trazado.
    width: parent.width
    height: parent.height

    // Solo se ve lo que queda por dentro de la línea del aro, que no se mueve con el panel.
    Item {
        id: view

        readonly property real cut: root.depth - root.ring - root.away
        readonly property bool invert: root.side === "top" || root.side === "left"
        readonly property bool alongY: root.side === "left" || root.side === "right"
        readonly property real lo: invert ? root.depth - cut : -20
        readonly property real hi: invert ? root.depth + 20 : cut
        x: alongY ? lo : -20
        y: alongY ? -20 : lo
        width: alongY ? Math.max(0, hi - lo) : root.along + 40
        height: alongY ? root.along + 40 : Math.max(0, hi - lo)
        clip: true

        Shape {
            x: -view.x
            y: -view.y
            width: root.width
            height: root.height
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: root.color
                strokeWidth: -1

                PathSvg { path: root.fillPath() }
            }
        }
    }
}
