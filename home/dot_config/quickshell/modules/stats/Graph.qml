import QtQuick
import qs.services

// Línea con área bajo ella; las muestras más nuevas a la derecha. max <= 0 escala al mayor valor.
Canvas {
    id: root

    property var values: []
    property int size: 60
    property real max: 1
    property color color: Theme.accent
    readonly property real ceiling: max > 0 ? max : Math.max(1, ...values) * 1.15

    onValuesChanged: requestPaint()
    onColorChanged: requestPaint()
    readonly property color grid: Theme.fg(0.06)
    onGridChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        ctx.strokeStyle = grid;
        ctx.lineWidth = 1;
        for (const q of [0.25, 0.5, 0.75]) {
            const y = Math.round(height * q) + 0.5;
            ctx.beginPath();
            ctx.moveTo(0, y);
            ctx.lineTo(width, y);
            ctx.stroke();
        }
        const n = values.length;
        if (n < 2)
            return;
        const step = width / (size - 1);
        const x0 = width - (n - 1) * step;
        const pts = values.map((v, i) => [x0 + i * step, height - 1 - (height - 2) * Math.min(v / ceiling, 1)]);
        ctx.beginPath();
        ctx.moveTo(pts[0][0], height);
        for (const p of pts)
            ctx.lineTo(p[0], p[1]);
        ctx.lineTo(pts[n - 1][0], height);
        ctx.closePath();
        const fill = ctx.createLinearGradient(0, 0, 0, height);
        fill.addColorStop(0, Qt.rgba(color.r, color.g, color.b, 0.35));
        fill.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0.02));
        ctx.fillStyle = fill;
        ctx.fill();
        ctx.beginPath();
        pts.forEach((p, i) => i === 0 ? ctx.moveTo(p[0], p[1]) : ctx.lineTo(p[0], p[1]));
        ctx.strokeStyle = color;
        ctx.lineWidth = 1.5;
        ctx.lineJoin = "round";
        ctx.stroke();
    }
}
