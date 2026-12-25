import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    panelWidth: 1020
    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]
    property var draft: []
    property int selected: 0
    readonly property var sel: draft[selected] ?? null
    readonly property bool dirty: signature(draft) !== signature(Monitors.current)
    readonly property int activeCount: draft.filter(m => !m.disabled).length
    property bool dragging: false

    function signature(list) {
        return JSON.stringify(list.map(m => [m.name, m.res, m.rate, Math.round(m.x), Math.round(m.y), m.scale, m.transform, m.disabled, m.mirror]));
    }

    function reset() {
        draft = Monitors.draftOf(Monitors.current);
        selected = Math.min(selected, Math.max(0, draft.length - 1));
    }

    function open() {
        Monitors.refresh();
        reset();
    }

    function patch(i, values) {
        const list = draft.slice();
        list[i] = Object.assign({}, list[i], values);
        draft = list;
    }

    // Tamaño lógico (tras escala y rotación), que es el que ocupa en el escritorio.
    function size(m) {
        const [w, h] = m.res.split("x").map(Number);
        const turned = m.transform % 2 === 1;
        return Qt.size((turned ? h : w) / m.scale, (turned ? w : h) / m.scale);
    }

    function ratesOf(m) {
        return m.modes.find(r => r.res === m.res)?.rates ?? [m.rate];
    }

    function pick(list, index, delta) {
        return list[Math.max(0, Math.min(list.length - 1, index + delta))];
    }

    function setResolution(delta) {
        const m = sel;
        const list = m.modes.map(r => r.res);
        const res = pick(list, list.indexOf(m.res), delta);
        const rates = m.modes.find(r => r.res === res).rates;
        patch(selected, { res: res, rate: Monitors.nearestRate(rates, Number(m.rate)) });
    }

    function setRate(delta) {
        const rates = ratesOf(sel);
        patch(selected, { rate: pick(rates, rates.indexOf(sel.rate), delta) });
    }

    function setScale(delta) {
        const index = scales.reduce((best, s, i) => Math.abs(s - sel.scale) < Math.abs(scales[best] - sel.scale) ? i : best, 0);
        patch(selected, { scale: pick(scales, index, delta) });
    }

    function setTransform(delta) {
        patch(selected, { transform: (sel.transform % 4 + delta + 4) % 4 });
    }

    function setDisabled(off) {
        // Siempre debe quedar una pantalla encendida.
        if (off && activeCount <= 1)
            return;
        patch(selected, { disabled: off, mirror: "" });
    }

    function setPrimary(on) {
        if (on && sel)
            Monitors.setPrimary(sel.name);
    }

    function mirrorTargets() {
        return draft.filter((m, i) => i !== selected && !m.disabled && !m.mirror).map(m => m.name);
    }

    function setMirror(delta) {
        const list = [""].concat(mirrorTargets());
        patch(selected, { mirror: pick(list, list.indexOf(sel.mirror), delta) });
    }

    // Pega los bordes de la caja a los de las demás cuando están cerca.
    function snap(index, x, y, threshold) {
        const me = size(draft[index]);
        let bestX = x, bestY = y, dx = threshold, dy = threshold;
        draft.forEach((o, i) => {
            if (i === index || o.disabled)
                return;
            const s = size(o);
            for (const t of [o.x + s.width, o.x - me.width, o.x, o.x + s.width - me.width]) {
                if (Math.abs(x - t) < dx) {
                    dx = Math.abs(x - t);
                    bestX = t;
                }
            }
            for (const t of [o.y + s.height, o.y - me.height, o.y, o.y + s.height - me.height]) {
                if (Math.abs(y - t) < dy) {
                    dy = Math.abs(y - t);
                    bestY = t;
                }
            }
        });
        return Qt.point(Math.round(bestX), Math.round(bestY));
    }

    component Arrow: MonoText {
        id: arrow

        property bool usable: true

        signal clicked

        width: 24
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        color: !usable ? Qt.rgba(1, 1, 1, 0.15) : arrowHover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 15

        HoverHandler {
            id: arrowHover
            cursorShape: arrow.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: arrow.usable
            onTapped: arrow.clicked()
        }
    }

    // Ajuste con ‹ valor ›.
    component Stepper: Item {
        id: stepper

        property string label
        property string value
        property bool canPrev: true
        property bool canNext: true

        signal step(int delta)

        width: parent ? parent.width : 0
        height: 44

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: stepper.label
            color: Qt.rgba(1, 1, 1, 0.45)
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            Arrow { text: "‹"; usable: stepper.canPrev; onClicked: stepper.step(-1) }

            MonoText {
                width: 130
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: stepper.value
            }

            Arrow { text: "›"; usable: stepper.canNext; onClicked: stepper.step(1) }
        }
    }

    // Opción doble en texto, como el off / on.
    component Choice: Item {
        id: choice

        property string label
        property string optA
        property string optB
        property bool aOn: true

        signal choose(bool onA)

        width: parent ? parent.width : 0
        height: 44

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: choice.label
            color: Qt.rgba(1, 1, 1, 0.45)
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            MonoText {
                text: choice.optA
                color: choice.aOn ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)

                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: choice.choose(true) }
            }

            MonoText { text: "/"; color: Qt.rgba(1, 1, 1, 0.45) }

            MonoText {
                text: choice.optB
                color: choice.aOn ? Qt.rgba(1, 1, 1, 0.45) : "#7aa2f7"

                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: choice.choose(false) }
            }
        }
    }

    PanelHead {
        title: "pantallas"
        side: root.activeCount + " de " + root.draft.length + (root.draft.length === 1 ? " activa" : " activas")
    }

    Sep {}

    Row {
        id: body

    // Disposición: cada caja es un monitor a escala; se arrastra para colocarlo.
    Item {
        id: editor

        // La escala solo depende de los tamaños, no de las posiciones: así no cambia mientras se arrastra.
        readonly property var sizes: root.draft.filter(m => !m.disabled).map(m => root.size(m))
        readonly property real spanW: sizes.reduce((a, s) => a + s.width, 0) + sizes.reduce((a, s) => Math.max(a, s.width), 0)
        readonly property real spanH: sizes.reduce((a, s) => a + s.height, 0) + sizes.reduce((a, s) => Math.max(a, s.height), 0)
        readonly property real factor: spanW > 0 ? Math.min(width / spanW, height / spanH) : 1
        // Centro de la disposición; se congela al arrastrar y, al soltar, se recoloca con una animación suave.
        readonly property var live: {
            let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
            root.draft.forEach(m => {
                if (m.disabled)
                    return;
                const s = root.size(m);
                x0 = Math.min(x0, m.x);
                y0 = Math.min(y0, m.y);
                x1 = Math.max(x1, m.x + s.width);
                y1 = Math.max(y1, m.y + s.height);
            });
            return x0 === Infinity ? Qt.point(0, 0) : Qt.point((x0 + x1) / 2, (y0 + y1) / 2);
        }
        property real centerX: 0
        property real centerY: 0
        readonly property real originX: width / 2 - centerX * factor
        readonly property real originY: height / 2 - centerY * factor

        function recenter() {
            centerX = live.x;
            centerY = live.y;
        }

        Behavior on centerX { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on centerY { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        width: 600
        height: Math.max(420, settings.height)
        clip: true

        Repeater {
            model: root.draft.length

            Rectangle {
                id: box

                required property int index
                readonly property var modelData: root.draft[index] ?? null
                readonly property bool current: index === root.selected
                readonly property size logical: modelData ? root.size(modelData) : Qt.size(0, 0)
                property point startAt

                visible: modelData !== null
                x: editor.originX + (modelData?.x ?? 0) * editor.factor
                y: editor.originY + (modelData?.y ?? 0) * editor.factor
                width: logical.width * editor.factor
                height: logical.height * editor.factor
                radius: 6
                color: current ? Qt.rgba(0.48, 0.64, 0.97, 0.1) : "transparent"
                border.width: 1
                border.color: current ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)
                opacity: modelData?.disabled ? 0.35 : 1
                z: current ? 1 : 0

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    MonoText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: box.modelData?.name ?? ""
                        color: box.current ? "#7aa2f7" : "#ffffff"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    MonoText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !box.modelData ? "" : box.modelData.disabled ? "apagada" : box.modelData.mirror ? "espejo de " + box.modelData.mirror : box.modelData.res.replace("x", " × ") + (box.modelData.name === Monitors.main ? " · principal" : "")
                        color: Qt.rgba(1, 1, 1, 0.45)
                        font.pixelSize: 9
                    }
                }
            }
        }

        // Un solo área estable: con un manejador dentro de cada caja, la caja se mueve bajo el cursor y el gesto salta.
        MouseArea {
            id: pointer

            property int grabbed: -1
            property point pressAt
            property point startAt

            function hit(px, py) {
                const order = [root.selected].concat(root.draft.map((m, i) => i).filter(i => i !== root.selected));
                for (const i of order) {
                    const m = root.draft[i];
                    if (!m)
                        continue;
                    const s = root.size(m);
                    const x = editor.originX + m.x * editor.factor;
                    const y = editor.originY + m.y * editor.factor;
                    if (px >= x && px <= x + s.width * editor.factor && py >= y && py <= y + s.height * editor.factor)
                        return i;
                }
                return -1;
            }

            anchors.fill: parent
            cursorShape: grabbed >= 0 ? Qt.SizeAllCursor : Qt.ArrowCursor
            onPressed: mouse => {
                grabbed = hit(mouse.x, mouse.y);
                if (grabbed < 0)
                    return;
                root.selected = grabbed;
                pressAt = Qt.point(mouse.x, mouse.y);
                startAt = Qt.point(root.draft[grabbed].x, root.draft[grabbed].y);
                root.dragging = !root.draft[grabbed].disabled;
            }
            onPositionChanged: mouse => {
                if (!root.dragging || grabbed < 0)
                    return;
                const at = root.snap(grabbed, startAt.x + (mouse.x - pressAt.x) / editor.factor, startAt.y + (mouse.y - pressAt.y) / editor.factor, 10 / editor.factor);
                root.patch(grabbed, { x: at.x, y: at.y });
            }
            onReleased: {
                grabbed = -1;
                if (root.dragging) {
                    root.dragging = false;
                    editor.recenter();
                }
            }
        }
    }


        Rectangle {
            width: 1
            height: body.height
            color: Qt.rgba(1, 1, 1, 0.07)
        }

        Column {
            id: settings

            width: root.width - 2 - 601

            Item {
                width: parent.width
                height: 44
                visible: root.sel !== null

                MonoText {
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sel?.name ?? ""
                    font.pixelSize: 13
                    font.bold: true
                }

                MonoText {
                    x: parent.width - width - 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: (root.sel?.label ?? "").toLowerCase()
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 11
                }
            }

            Column {
                width: parent.width
                visible: root.sel !== null && !root.sel.disabled

                Stepper {
                    label: "resolución"
                    value: (root.sel?.res ?? "").replace("x", " × ")
                    canPrev: (root.sel?.modes ?? []).findIndex(r => r.res === root.sel.res) > 0
                    canNext: (root.sel?.modes ?? []).findIndex(r => r.res === root.sel.res) < (root.sel?.modes.length ?? 0) - 1
                    onStep: delta => root.setResolution(delta)
                }

                Stepper {
                    label: "frecuencia"
                    value: root.sel ? Number(root.sel.rate) + " Hz" : ""
                    canPrev: root.sel ? root.ratesOf(root.sel).indexOf(root.sel.rate) > 0 : false
                    canNext: root.sel ? root.ratesOf(root.sel).indexOf(root.sel.rate) < root.ratesOf(root.sel).length - 1 : false
                    onStep: delta => root.setRate(delta)
                }

                Stepper {
                    label: "escala"
                    value: root.sel ? Math.round(root.sel.scale * 100) + " %" : ""
                    canPrev: root.sel ? root.sel.scale > root.scales[0] : false
                    canNext: root.sel ? root.sel.scale < root.scales[root.scales.length - 1] : false
                    onStep: delta => root.setScale(delta)
                }

                Stepper {
                    label: "rotación"
                    value: root.sel ? (root.sel.transform % 4) * 90 + "°" : ""
                    onStep: delta => root.setTransform(delta)
                }

                Stepper {
                    visible: root.draft.length > 1
                    height: visible ? 44 : 0
                    label: "espejo de"
                    value: root.sel?.mirror || "ninguno"
                    canPrev: root.sel ? root.mirrorTargets().length > 0 && root.sel.mirror !== "" : false
                    canNext: root.sel ? root.mirrorTargets().length > 0 && root.sel.mirror !== root.mirrorTargets()[root.mirrorTargets().length - 1] : false
                    onStep: delta => root.setMirror(delta)
                }
            }

            Choice {
                visible: root.sel !== null
                height: visible ? 44 : 0
                label: "pantalla"
                optA: "encendida"
                optB: "apagada"
                aOn: !(root.sel?.disabled ?? false)
                onChoose: on => root.setDisabled(!on)
            }

            Choice {
                visible: root.sel !== null && !root.sel.disabled && !root.sel.mirror
                height: visible ? 44 : 0
                label: "principal"
                optA: "sí"
                optB: "no"
                aOn: root.sel?.name === Monitors.main
                onChoose: on => root.setPrimary(on)
            }
        }
    }

    Sep {}

    Row {
        Repeater {
            model: [{ label: "restablecer" }, { label: "aplicar" }]

            Item {
                id: foot

                required property var modelData
                required property int index
                readonly property bool apply: index === 1
                readonly property bool usable: root.dirty && !Monitors.pending

                width: (root.width - 2) / 2
                height: 44

                MonoText {
                    anchors.centerIn: parent
                    text: foot.modelData.label
                    color: !foot.usable ? Qt.rgba(1, 1, 1, 0.25) : foot.apply ? "#7aa2f7" : "#ffffff"
                    opacity: footHover.hovered && foot.usable ? 0.7 : 1
                }

                HoverHandler {
                    id: footHover
                    cursorShape: foot.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                TapHandler {
                    enabled: foot.usable
                    onTapped: foot.apply ? Monitors.apply(root.draft) : root.reset()
                }
            }
        }
    }

    onDraftChanged: if (!dragging) editor.recenter()

    Connections {
        target: Monitors

        function onCurrentChanged() {
            root.reset();
        }
    }
}
