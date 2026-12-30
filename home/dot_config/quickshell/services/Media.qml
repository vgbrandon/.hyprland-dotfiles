pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var players: Mpris.players.values
    // Identidad elegida a mano; vacío sigue al que esté sonando.
    property string chosen: ""
    readonly property var player: {
        const picked = players.find(p => p.identity === chosen);
        return picked ?? players.find(p => p.isPlaying) ?? players[0] ?? null;
    }
    readonly property bool playing: player?.isPlaying ?? false
    // Con el panel abierto se refresca la posición, que MPRIS no emite por sí sola.
    property int viewers: 0

    function choose(p) {
        chosen = p.identity;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.viewers > 0 && root.playing
        onTriggered: root.player?.positionChanged()
    }
}
