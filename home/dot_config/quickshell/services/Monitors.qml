pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Estado real de los monitores, en la misma forma que un borrador (ver draftOf).
    property var current: []
    // Lo que había antes de aplicar: a esto se vuelve si no se confirma.
    property var previous: []
    property var applied: []
    property bool pending: false
    property int remaining: 0
    readonly property int timeout: 15
    // Fuera de chezmoi: lo que se guarda aquí sobrevive a «chezmoi apply».
    readonly property string localFile: Quickshell.env("HOME") + "/.config/hypr/modules/monitors.lua"

    // Monitor principal: el único con barra. Se guarda aparte de Hyprland, que no tiene ese concepto.
    property string primary: ""
    readonly property string main: {
        const active = current.filter(m => !m.disabled && !m.mirror).map(m => m.name);
        if (active.includes(primary))
            return primary;
        return active[0] ?? Quickshell.screens[0]?.name ?? "";
    }

    function setPrimary(name) {
        primary = name;
        primaryFile.setText(name + "\n");
    }

    Component.onCompleted: refresh()

    function refresh() {
        query.running = true;
    }

    // Resoluciones disponibles con sus frecuencias, de mayor a menor.
    function parseModes(modes) {
        const byRes = {};
        for (const s of modes) {
            const m = s.match(/^(\d+)x(\d+)@([\d.]+)Hz$/);
            if (!m)
                continue;
            const key = m[1] + "x" + m[2];
            byRes[key] = byRes[key] ?? { res: key, area: m[1] * m[2], rates: [] };
            const rate = Number(m[3]).toFixed(2);
            if (!byRes[key].rates.includes(rate))
                byRes[key].rates.push(rate);
        }
        const list = Object.values(byRes);
        list.forEach(r => r.rates.sort((a, b) => b - a));
        return list.sort((a, b) => b.area - a.area);
    }

    function nearestRate(rates, hz) {
        return rates.reduce((best, r) => Math.abs(r - hz) < Math.abs(best - hz) ? r : best, rates[0]);
    }

    function fromHyprland(json) {
        return json.map(m => {
            const modes = parseModes(m.availableModes);
            const res = m.width + "x" + m.height;
            const entry = modes.find(r => r.res === res);
            return {
                name: m.name,
                label: (m.make + " " + m.model).trim(),
                res: res,
                rate: entry ? nearestRate(entry.rates, m.refreshRate) : Number(m.refreshRate).toFixed(2),
                x: m.x,
                y: m.y,
                scale: m.scale,
                transform: m.transform,
                disabled: m.disabled,
                mirror: m.mirrorOf === "none" ? "" : m.mirrorOf,
                modes: modes
            };
        });
    }

    // Copia editable: los objetos de `current` no se tocan.
    function draftOf(list) {
        return list.map(m => Object.assign({}, m));
    }

    function toLua(list) {
        return list.map(m => {
            if (m.disabled)
                return `hl.monitor({ output = "${m.name}", disabled = true })`;
            const mirror = m.mirror ? `, mirror = "${m.mirror}"` : "";
            return `hl.monitor({ output = "${m.name}", mode = "${m.res}@${m.rate}", position = "${Math.round(m.x)}x${Math.round(m.y)}", scale = ${m.scale}, transform = ${m.transform}${mirror} })`;
        }).join("\n");
    }

    function run(list) {
        applyProc.command = ["hyprctl", "eval", toLua(list)];
        applyProc.running = true;
    }

    // Aplica sin guardar: hasta confirmar, se revierte solo.
    function apply(list) {
        if (pending)
            return;
        previous = current;
        applied = list;
        remaining = timeout;
        pending = true;
        run(list);
        countdown.restart();
    }

    function keep() {
        countdown.stop();
        pending = false;
        // El último bloque cubre monitores nuevos que aún no están en la lista.
        saveFile.setText("-- Escrito por el panel de pantallas de quickshell.\n" + toLua(applied) + '\nhl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })\n');
    }

    function revert() {
        countdown.stop();
        pending = false;
        run(previous);
    }

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            root.remaining--;
            if (root.remaining <= 0)
                root.revert();
        }
    }

    Process {
        id: query

        running: true
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.current = root.fromHyprland(JSON.parse(text))
        }
    }

    Process {
        id: applyProc

        onExited: settle.restart()
    }

    // Hyprland termina de aplicar el cambio un instante después de que hyprctl vuelva.
    Timer {
        id: settle

        interval: 700
        onTriggered: root.refresh()
    }

    FileView {
        id: saveFile

        path: root.localFile
    }

    FileView {
        id: primaryFile

        path: Quickshell.env("HOME") + "/.local/state/primary-monitor"
        onLoaded: root.primary = text().trim()
    }
}
