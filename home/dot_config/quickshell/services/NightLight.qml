pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int minTemp: 2500
    readonly property int maxTemp: 6500
    readonly property string file: Quickshell.env("HOME") + "/.local/state/quickshell/nightlight.json"

    property bool manual: false
    property int temperature: 4000
    property bool scheduled: false
    // Minutos desde las 00:00; la ventana puede cruzar la medianoche.
    property int from: 20 * 60
    property int to: 7 * 60

    property int now: minutesNow()
    readonly property bool inWindow: from <= to ? now >= from && now < to : now >= from || now < to
    readonly property bool active: manual || (scheduled && inWindow)
    // Temperatura que se aplica de verdad: 6500 K es el color neutro de la pantalla.
    readonly property int applied: active ? temperature : maxTemp

    property bool ready: false

    function minutesNow() {
        const d = new Date();
        return d.getHours() * 60 + d.getMinutes();
    }

    function clock(minutes) {
        const h = Math.floor(minutes / 60) % 24;
        const m = minutes % 60;
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    function setManual(on) {
        manual = on;
        save();
    }

    function setTemperature(k) {
        temperature = Math.max(minTemp, Math.min(maxTemp, Math.round(k / 100) * 100));
    }

    function setScheduled(on) {
        scheduled = on;
        save();
    }

    function setWindow(f, t) {
        from = ((f % 1440) + 1440) % 1440;
        to = ((t % 1440) + 1440) % 1440;
        save();
    }

    function save() {
        if (!ready)
            return;
        store.setText(JSON.stringify({
            manual: manual,
            temperature: temperature,
            scheduled: scheduled,
            from: from,
            to: to
        }));
    }

    // hyprsunset solo atiende a hyprctl si el demonio está en marcha.
    function apply() {
        const cmd = applied >= maxTemp ? "identity" : "temperature " + applied;
        runner.command = ["sh", "-c", "pgrep -x hyprsunset >/dev/null || { uwsm app -- hyprsunset >/dev/null 2>&1 & sleep 0.6; }; hyprctl hyprsunset " + cmd];
        runner.running = false;
        runner.running = true;
    }

    onAppliedChanged: if (ready)
        apply()

    Process {
        id: runner
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/quickshell"]
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = root.minutesNow()
    }

    // Mientras se arrastra el deslizador solo se aplica; se guarda al soltar.
    Timer {
        id: saveDelay
        interval: 600
        onTriggered: root.save()
    }
    onTemperatureChanged: if (ready)
        saveDelay.restart()

    FileView {
        id: store

        path: root.file
        blockLoading: true
        onLoaded: {
            try {
                const s = JSON.parse(text());
                root.manual = s.manual === true;
                root.temperature = s.temperature ?? root.temperature;
                root.scheduled = s.scheduled === true;
                root.from = s.from ?? root.from;
                root.to = s.to ?? root.to;
            } catch (e) {}
        }
    }

    Component.onCompleted: {
        mkdir.running = true;
        ready = true;
        apply();
    }
}
