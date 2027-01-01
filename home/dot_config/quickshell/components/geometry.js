.pragma library

// Trazado SVG de un panel que sale del marco. Se solapa con el aro, así que los dos se ven como una sola pieza.
// e: { side, width, height (pantalla), line (grosor del marco en ese lado), start, length (a lo largo del borde),
//      out (lo que sobresale ahora), base (lo que se mete bajo el aro),
//      startWall, endWall (los costados), flushStart, flushEnd, curve, spill, corner }
function panel(e) {
    const h = e.out;
    if (h < 0.05)
        return "";

    // a va a lo largo del borde; d, del borde hacia dentro.
    const at = {
        top: (a, d) => [a, e.line + d],
        bottom: (a, d) => [a, e.height - e.line - d],
        left: (a, d) => [e.line + d, a],
        right: (a, d) => [e.width - e.line - d, a]
    }[e.side];
    const pt = (a, d) => at(a, d).map(v => v.toFixed(2)).join(",");

    // Un extremo, del borde a la punta; s apunta hacia fuera del panel.
    function end(a, s, flush, wall) {
        if (flush) {
            // Pegado al costado, la esquina del marco avanza con el panel: con h a 0 coincide con la que ya había.
            const r = e.corner, z = 0.4477;
            return [[a + s * e.base, -e.base], [a + s * e.base, h + r], [a, h + r],
                [a, h + r * z], [a - s * r * z, h], [a - s * r, h]];
        }
        const k = 0.6;
        // Limitadas a la mitad de lo que sobresale, la unión y la esquina caben aunque el panel apenas asome.
        const y = Math.min(e.curve, h / 2);
        const flat = 1 - Math.min(1, h / (2 * e.curve));
        const c = Math.min(e.length / 2, e.curve + flat * e.spill);
        const f = Math.max(0, Math.min(c, Math.abs(wall - a) - e.corner));
        // Inclina la tangente del punto medio al principio; sin esto los primeros cuadros muestran un escalón.
        const hx = flat * f * 0.36, hy = y * k;
        return [[a + s * f, -e.base], [a + s * f, 0],
            [a + s * f * (1 - k), 0], [a + s * hx, y - hy], [a, y],
            [a, h - y],
            [a - s * hx, h - y + hy], [a - s * c * (1 - k), h], [a - s * c, h]];
    }

    // Recta hasta cada punto, salvo los tríos de una curva; `curves` dice dónde empieza cada trío.
    function trace(points, curves) {
        let d = "";
        for (let i = 0; i < points.length; i++) {
            if (curves.includes(i)) {
                d += ` C${pt(...points[i])} ${pt(...points[i + 1])} ${pt(...points[i + 2])}`;
                i += 2;
            } else {
                d += ` L${pt(...points[i])}`;
            }
        }
        return d;
    }

    const first = end(e.start, -1, e.flushStart, e.startWall);
    const last = end(e.start + e.length, 1, e.flushEnd, e.endWall).reverse();
    return "M" + (trace(first, e.flushStart ? [3] : [2, 6])
        + trace(last, e.flushEnd ? [1] : [1, 5])).slice(2) + " Z";
}
