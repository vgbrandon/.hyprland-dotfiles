import QtQuick

// Rueda de tonos con una plantilla de Matsuda encima. 0° a la derecha, en sentido antihorario.
Canvas {
    id: root

    property var harmony: null
    // { h, filled }: los tonos de la imagen van huecos y los acentos, rellenos.
    property var dots: []
    property real thickness: 20
    readonly property var wheel: Report.data ? Report.data.wheel : []

    onHarmonyChanged: requestPaint()
    onDotsChanged: requestPaint()
    onWheelChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (wheel.length !== 360)
            return;
        const center = width / 2;
        const outer = center - 2;
        const inner = outer - thickness;
        const angle = h => -h * Math.PI / 180;
        const inside = h => harmony === null || harmony.sectors.some(([middle, half]) => {
            const delta = ((h - middle - harmony.rotation) % 360 + 540) % 360 - 180;
            return Math.abs(delta) <= half;
        });

        for (let h = 0; h < 360; h += 2) {
            // Mezclado y no transparente: los sectores se solapan y se verían las juntas.
            ctx.fillStyle = inside(h) ? wheel[h] : Qt.tint(Report.background, Qt.alpha(wheel[h], 0.18));
            ctx.beginPath();
            ctx.arc(center, center, outer, angle(h - 0.2), angle(h + 2.8), true);
            ctx.arc(center, center, inner, angle(h + 2.8), angle(h - 0.2), false);
            ctx.fill();
        }

        if (harmony !== null) {
            ctx.fillStyle = Qt.alpha(Report.text, 0.1);
            for (const [middle, half] of harmony.sectors) {
                ctx.beginPath();
                ctx.moveTo(center, center);
                ctx.arc(center, center, inner - 3, angle(middle + harmony.rotation - half), angle(middle + harmony.rotation + half), true);
                ctx.fill();
            }
        }

        for (const dot of dots) {
            const reach = dot.filled ? inner * 0.78 : inner * 0.48;
            const x = center + Math.cos(angle(dot.h)) * reach;
            const y = center + Math.sin(angle(dot.h)) * reach;
            ctx.beginPath();
            ctx.arc(x, y, dot.filled ? 9 : 5, 0, Math.PI * 2);
            if (dot.filled) {
                ctx.fillStyle = dot.color;
                ctx.fill();
            } else {
                ctx.lineWidth = 2;
                ctx.strokeStyle = Report.text;
                ctx.stroke();
            }
        }
    }
}
