.pragma library

// Trazado SVG del marco: la pantalla menos un hueco que los paneles deforman al salir de su borde.
// e: { width, height, left, top, right, bottom (grosor de cada lado), radius, curve, spill,
//      bar: { side, size }, panels: [{ side, center, length, depth, p }] }
// length va a lo largo del borde, depth es lo que sobresale abierto y p va de 0 (cerrado) a 1 (abierto).

// Cada curva son 4 puntos (inicio, dos controles y fin) y entre curvas va una recta.
function trace(points) {
    return points.map((q, i) => (i % 4 === 0 ? "L" : i % 4 === 1 ? "C" : " ")
        + q[0].toFixed(2) + "," + q[1].toFixed(2)).join("");
}

// Mitad de un panel, del borde a la punta: unión cóncava, tramo recto y esquina convexa.
function half(e, m, h, room) {
    const k = 0.6;
    // Limitadas a la mitad de lo que sobresale, la unión y la esquina caben aunque el panel apenas asome.
    const y = Math.min(e.curve, h / 2);
    const flat = 1 - Math.min(1, h / (2 * e.curve));
    const c = Math.min(m, e.curve + flat * e.spill);
    const f = Math.max(0, Math.min(c, room));
    // Inclina la tangente del punto medio al principio; sin esto los primeros cuadros muestran un escalón.
    const hx = flat * f * 0.36, hy = y * k;
    return [[m + f, 0], [m + f * (1 - k), 0], [m + hx, y - hy], [m, y],
        [m, h - y], [m - hx, h - y + hy], [m - c * (1 - k), h], [m - c, h]];
}

// Paneles de un lado, en el sentido en que se recorre el hueco (horario).
function side(e, name) {
    const place = {
        top: (a, d) => [a, e.top + d],
        right: (a, d) => [e.width - e.right - d, a],
        bottom: (a, d) => [a, e.height - e.bottom - d],
        left: (a, d) => [e.left + d, a]
    }[name];
    const horizontal = name === "top" || name === "bottom";
    const first = (horizontal ? e.left : e.top) + e.radius;
    const last = (horizontal ? e.width - e.right : e.height - e.bottom) - e.radius;
    const dir = name === "top" || name === "right" ? 1 : -1;

    return e.panels.filter(p => p.side === name && p.p * p.depth > 0.05)
        .sort((a, b) => (a.center - b.center) * dir)
        .map(p => {
            const h = p.p * p.depth, m = p.length / 2;
            const edge = s => half(e, m, h, s > 0 ? last - p.center - m : p.center - m - first)
                .map(q => place(p.center + s * q[0], q[1]));
            return trace(edge(-dir).concat(edge(dir).reverse()));
        }).join("");
}

function frame(e) {
    const r = e.radius, x = e.left, y = e.top, x2 = e.width - e.right, y2 = e.height - e.bottom;
    if (x2 - x < 2 * r || y2 - y < 2 * r)
        return "";
    // La barra pinta su propia franja: se deja fuera para que no importe cuál de las dos ventanas queda encima.
    const cut = name => e.bar.side === name ? e.bar.size : 0;
    const arc = (ax, ay) => `A${r},${r} 0 0 1 ${ax},${ay}`;
    return `M${cut("left")},${cut("top")} H${e.width - cut("right")} V${e.height - cut("bottom")} H${cut("left")} Z `
        + `M${x + r},${y} ${side(e, "top")} L${x2 - r},${y} ${arc(x2, y + r)} `
        + `${side(e, "right")} L${x2},${y2 - r} ${arc(x2 - r, y2)} `
        + `${side(e, "bottom")} L${x + r},${y2} ${arc(x, y2 - r)} `
        + `${side(e, "left")} L${x},${y + r} ${arc(x + r, y)} Z`;
}
