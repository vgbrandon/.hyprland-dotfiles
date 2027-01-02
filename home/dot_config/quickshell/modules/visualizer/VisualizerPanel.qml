import QtQuick
import QtQuick.Shapes
import qs.services

// El borde de la pantalla se ondula con el espectro: misma pieza que el marco, sin recuadro.
Item {
    id: root

    property bool atTop: false
    property real ring: Settings.frame
    // 0 recogido en la línea del marco, 1 a toda altura.
    property real progress: 1
    readonly property real crest: 45
    readonly property real amplitude: crest * progress

    height: crest + 3 + ring
    visible: progress > 0

    // Línea base: donde acaba el aro; el relleno baja hasta el borde de la pantalla.
    readonly property real base: atTop ? ring : height - ring
    readonly property real edge: atTop ? 0 : height

    // Altura de la cresta más alta ahora mismo: el degradado se estira hasta ella para que se note aun con poco volumen.
    readonly property real peak: Math.max(16, amplitude * Math.min(1, Math.max(0, ...Cava.levels)))

    // 0 en los extremos con pendiente plana y 1 pasado el tramo de enlace: la onda entra tangente a la línea del marco.
    function taper(t) {
        const k = Math.min(1, Math.min(t, 1 - t) / 0.12);
        return k * k * (3 - 2 * k);
    }

    // Grosor de lo que hay en cada costado: el aro, o cero si ahí está la barra.
    property real startRing: ring
    property real endRing: ring
    readonly property real fillet: 10

    readonly property real x0: startRing + fillet
    readonly property real x1: width - endRing - fillet
    readonly property real wall: base + (atTop ? 1 : -1) * fillet
    readonly property int sweep: atTop ? 1 : 0

    // Curvas cóncavas de unión con el aro, como en los demás paneles fusionados: del color del marco, para que la esquina sea una sola pieza.
    readonly property string joins: {
        // A pantalla completa no hay marco al que unirse.
        if (!visible || ring === 0)
            return "";
        const r = fillet;
        return `M0,${edge} L0,${wall} L${startRing},${wall} A${r},${r} 0 0 ${sweep} ${x0},${base} L${x0},${edge} Z`
            + ` M${width},${edge} L${width},${wall} L${width - endRing},${wall} A${r},${r} 0 0 ${1 - sweep} ${x1},${base} L${x1},${edge} Z`;
    }

    // Cuerpo de la onda según el diseño, entre las dos uniones, apoyado en el borde de la pantalla.
    readonly property string outline: {
        if (!visible)
            return "";
        const n = Cava.bars;
        const dir = atTop ? 1 : -1;
        const step = (x1 - x0) / (n - 1);
        const x = i => x0 + i * step;
        const y = i => base + dir * amplitude * Math.min(Cava.levels[i] ?? 0, 1) * taper(i / (n - 1));
        let d = `M${x0},${edge} L${x0},${base}`;
        switch (Settings.visualizerStyle) {
        case "peaks":
            for (let i = 0; i < n; i++)
                d += ` L${x(i)},${y(i)}`;
            break;
        case "steps":
            for (let i = 0; i < n; i++)
                d += ` L${Math.max(x0, x(i) - step / 2)},${y(i)} L${Math.min(x1, x(i) + step / 2)},${y(i)}`;
            break;
        default:
            // Onda: cuadráticas hacia el punto medio entre muestras.
            d += ` L${x(0)},${y(0)}`;
            for (let i = 1; i < n - 1; i++)
                d += ` Q${x(i)},${y(i)} ${(x(i) + x(i + 1)) / 2},${(y(i) + y(i + 1)) / 2}`;
            d += ` L${x(n - 1)},${y(n - 1)}`;
        }
        return d + ` L${x1},${edge} Z`;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.background
            strokeWidth: -1

            PathSvg { path: root.joins }
        }

        ShapePath {
            strokeWidth: -1
            // Del color del marco en la línea del aro (y bajo ella, por el relleno), así no se nota la unión; se enciende pronto hacia la cresta.
            fillGradient: LinearGradient {
                x1: 0
                y1: root.base
                x2: 0
                y2: root.base + (root.atTop ? 1 : -1) * root.peak

                GradientStop { position: 0; color: Theme.background }
                GradientStop { position: 0.2; color: Theme.accentDim }
                GradientStop { position: 0.6; color: Theme.accent }
                GradientStop { position: 1; color: Theme.secondary }
            }

            PathSvg { path: root.outline }
        }
    }
}
