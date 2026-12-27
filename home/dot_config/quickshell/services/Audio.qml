pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property var sinks: nodes.filter(n => n.isSink && !n.isStream)
    readonly property var sources: nodes.filter(n => !n.isSink && !n.isStream)
    // Aplicaciones que reproducen sonido.
    readonly property var streams: nodes.filter(n => n.isSink && n.isStream)

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property string icon: muted || volume <= 0 ? "󰝟" : volume < 0.34 ? "󰕿" : volume < 0.67 ? "󰖀" : "󰕾"

    // Solo los nodos de audio: Pipewire.nodes también trae vídeo y MIDI.
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)

    // Cambio de volumen o silencio del sink por defecto, venga de teclas, rueda o cualquier aplicación.
    signal adjusted

    // Al arrancar o cambiar de sink Pipewire publica el volumen de golpe: eso no es un ajuste del usuario.
    Timer {
        id: quiet

        interval: 1000
        running: true
    }

    onSinkChanged: quiet.restart()

    Connections {
        target: root.sink?.audio ?? null

        function onVolumeChanged() {
            if (!quiet.running)
                root.adjusted();
        }

        function onMutedChanged() {
            if (!quiet.running)
                root.adjusted();
        }
    }

    // Sin el tracker los nodos no publican volumen ni mute.
    PwObjectTracker {
        objects: root.nodes
    }

    function clamp(v) {
        return Math.max(0, Math.min(1, v));
    }

    function setVolume(node, v) {
        if (node?.audio) {
            node.audio.muted = false;
            node.audio.volume = clamp(v);
        }
    }

    function toggleMute(node) {
        if (node?.audio)
            node.audio.muted = !node.audio.muted;
    }

    function nudge(delta) {
        setVolume(sink, volume + delta);
    }

    function name(node) {
        if (!node)
            return "—";
        return (node.nickname || node.description || node.name).replace(/ Digital Stereo| Analog Stereo| Stereo/g, "");
    }

    function label(node) {
        return node.properties["application.name"] || node.nickname || node.description || node.name;
    }
}
