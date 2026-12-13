import QtQuick
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    readonly property int margin: 10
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

    implicitWidth: 1020
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"

    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    component Chevron: Item {
        id: chevron

        property string glyph
        property bool enabled: true

        signal clicked

        width: 28
        height: 28

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: Qt.rgba(1, 1, 1, chevron.enabled ? (tap.pressed ? 0.1 : hover.hovered ? 0.06 : 0) : 0)
        }

        Text {
            anchors.centerIn: parent
            text: chevron.glyph
            color: Qt.rgba(1, 1, 1, chevron.enabled ? 0.8 : 0.2)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
        }

        HoverHandler {
            id: hover
            cursorShape: chevron.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            id: tap
            enabled: chevron.enabled
            onTapped: chevron.clicked()
        }
    }

    component Stepper: Item {
        id: stepper

        property string label
        property string value
        property bool canPrev: true
        property bool canNext: true

        signal step(int delta)

        width: parent ? parent.width : 0
        height: 46

        Text {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: stepper.label
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter

            Chevron { glyph: ""; enabled: stepper.canPrev; onClicked: stepper.step(-1) }

            Text {
                width: 150
                height: 28
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: stepper.value
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
            }

            Chevron { glyph: ""; enabled: stepper.canNext; onClicked: stepper.step(1) }
        }
    }

    ClippingRectangle {
        id: frame

        x: root.margin
        y: root.margin
        width: parent.width - root.margin * 2
        height: column.height + 2
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            id: column

            x: 1
            y: 1
            width: parent.width - 2

            Item {
                width: parent.width
                height: 60

                Column {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "Pantallas"
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        font.bold: true
                    }

                    Text {
                        text: root.activeCount + " de " + root.draft.length + (root.draft.length === 1 ? " activa" : " activas")
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }
            }

            Separator {}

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
                        color: current ? Qt.rgba(0.48, 0.64, 0.97, 0.15) : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: current ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)
                        opacity: modelData?.disabled ? 0.35 : 1
                        z: current ? 1 : 0

                        Column {
                            anchors.centerIn: parent
                            spacing: 2

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: box.modelData?.name ?? ""
                                color: "#ffffff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: !box.modelData ? "" : box.modelData.disabled ? "apagada" : box.modelData.mirror ? "espejo de " + box.modelData.mirror : box.modelData.res.replace("x", " × ") + (box.modelData.name === Monitors.main ? " · principal" : "")
                                color: Qt.rgba(1, 1, 1, 0.55)
                                font.family: "JetBrainsMono Nerd Font"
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

                width: column.width - 601

            Item {
                width: parent.width
                height: 36
                visible: root.sel !== null

                Text {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sel?.name ?? ""
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                    font.bold: true
                }

                Text {
                    x: parent.width - width - 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sel?.label ?? ""
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }
            }

            Column {
                width: parent.width
                visible: root.sel !== null && !root.sel.disabled

                Separator {}

                Stepper {
                    label: "Resolución"
                    value: (root.sel?.res ?? "").replace("x", " × ")
                    canPrev: (root.sel?.modes ?? []).findIndex(r => r.res === root.sel.res) > 0
                    canNext: (root.sel?.modes ?? []).findIndex(r => r.res === root.sel.res) < (root.sel?.modes.length ?? 0) - 1
                    onStep: delta => root.setResolution(delta)
                }

                Separator {}

                Stepper {
                    label: "Frecuencia"
                    value: root.sel ? Number(root.sel.rate) + " Hz" : ""
                    canPrev: root.sel ? root.ratesOf(root.sel).indexOf(root.sel.rate) > 0 : false
                    canNext: root.sel ? root.ratesOf(root.sel).indexOf(root.sel.rate) < root.ratesOf(root.sel).length - 1 : false
                    onStep: delta => root.setRate(delta)
                }

                Separator {}

                Stepper {
                    label: "Escala"
                    value: root.sel ? Math.round(root.sel.scale * 100) + " %" : ""
                    canPrev: root.sel ? root.sel.scale > root.scales[0] : false
                    canNext: root.sel ? root.sel.scale < root.scales[root.scales.length - 1] : false
                    onStep: delta => root.setScale(delta)
                }

                Separator {}

                Stepper {
                    label: "Rotación"
                    value: root.sel ? (root.sel.transform % 4) * 90 + "°" : ""
                    onStep: delta => root.setTransform(delta)
                }

                Separator {
                    visible: root.draft.length > 1
                }

                Stepper {
                    visible: root.draft.length > 1
                    height: visible ? 46 : 0
                    label: "Espejo de"
                    value: root.sel?.mirror || "Ninguno"
                    canPrev: root.sel ? root.mirrorTargets().length > 0 && root.sel.mirror !== "" : false
                    canNext: root.sel ? root.mirrorTargets().length > 0 && root.sel.mirror !== root.mirrorTargets()[root.mirrorTargets().length - 1] : false
                    onStep: delta => root.setMirror(delta)
                }
            }

            Separator {}

            Item {
                width: parent.width
                height: 46
                visible: root.sel !== null

                Text {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Pantalla"
                    color: Qt.rgba(1, 1, 1, 0.6)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }

                ClippingRectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170
                    height: 28
                    radius: 8
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.14)

                    Row {
                        anchors.fill: parent

                        Repeater {
                            model: [{ label: "Encendida", off: false }, { label: "Apagada", off: true }]

                            Item {
                                id: option

                                required property var modelData
                                required property int index
                                readonly property bool current: (root.sel?.disabled ?? false) === modelData.off

                                width: parent.width / 2
                                height: parent.height

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.leftMargin: option.index === 0 ? -1 : 0
                                    anchors.rightMargin: option.index === 1 ? -1 : 0
                                    color: option.current ? Qt.rgba(0.48, 0.64, 0.97, 0.15) : hover.hovered ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: option.modelData.label
                                    color: option.current ? "#ffffff" : Qt.rgba(1, 1, 1, 0.6)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                }

                                HoverHandler {
                                    id: hover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: root.setDisabled(option.modelData.off)
                                }
                            }
                        }
                    }
                }
            }

            Separator {
                visible: root.sel !== null && !root.sel.disabled && !root.sel.mirror
            }

            Item {
                width: parent.width
                height: 46
                visible: root.sel !== null && !root.sel.disabled && !root.sel.mirror

                Text {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Principal"
                    color: Qt.rgba(1, 1, 1, 0.6)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }

                ClippingRectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170
                    height: 28
                    radius: 8
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.14)

                    Row {
                        anchors.fill: parent

                        Repeater {
                            model: [{ label: "Sí", off: true }, { label: "No", off: false }]

                            Item {
                                id: option

                                required property var modelData
                                required property int index
                                readonly property bool current: (root.sel?.name === Monitors.main) === modelData.off

                                width: parent.width / 2
                                height: parent.height

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.leftMargin: option.index === 0 ? -1 : 0
                                    anchors.rightMargin: option.index === 1 ? -1 : 0
                                    color: option.current ? Qt.rgba(0.48, 0.64, 0.97, 0.15) : hover.hovered ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: option.modelData.label
                                    color: option.current ? "#ffffff" : Qt.rgba(1, 1, 1, 0.6)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                }

                                HoverHandler {
                                    id: hover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: root.setPrimary(option.modelData.off)
                                }
                            }
                        }
                    }
                }
            }

            }
            }

            Separator {}

            Row {
                Repeater {
                    model: [{ label: "Restablecer" }, { label: "Aplicar" }]

                    Row {
                        id: foot

                        required property var modelData
                        required property int index
                        readonly property bool apply: index === 1
                        readonly property bool usable: root.dirty && !Monitors.pending

                        Item {
                            width: (column.width - 1) / 2
                            height: 48

                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: foot.index === 0 ? -1 : 0
                                anchors.rightMargin: foot.index === 1 ? -1 : 0
                                anchors.bottomMargin: -1
                                color: foot.usable ? (tap.pressed ? Qt.rgba(1, 1, 1, 0.1) : hover.hovered ? (foot.apply ? Qt.rgba(0.48, 0.64, 0.97, 0.22) : Qt.rgba(1, 1, 1, 0.05)) : (foot.apply ? Qt.rgba(0.48, 0.64, 0.97, 0.15) : "transparent")) : "transparent"
                            }

                            Text {
                                anchors.centerIn: parent
                                text: foot.modelData.label
                                color: foot.usable ? (foot.apply ? "#7aa2f7" : "#ffffff") : Qt.rgba(1, 1, 1, 0.3)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                            }

                            HoverHandler {
                                id: hover
                                cursorShape: foot.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                            }

                            TapHandler {
                                id: tap
                                enabled: foot.usable
                                onTapped: foot.apply ? Monitors.apply(root.draft) : root.reset()
                            }
                        }

                        Rectangle {
                            visible: foot.index === 0
                            width: 1
                            height: 48
                            color: Qt.rgba(1, 1, 1, 0.07)
                        }
                    }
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
