pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    // Debe coincidir con `bars` de cava.conf.
    readonly property int bars: 64
    // Cada barra de 0 a 1.
    property var levels: []
    // Hay audio sonando; vuelve a false tras un rato de silencio.
    property bool sound: false

    function parse(line) {
        const values = line.split(";").filter(v => v !== "").map(v => Number(v) / 100);
        if (values.length === 0)
            return;
        levels = values;
        if (Math.max(...values) > 0.03) {
            sound = true;
            quiet.restart();
        }
    }

    // El silencio no se declara al primer fotograma a cero: cava los emite entre notas.
    Timer {
        id: quiet

        interval: 1500
        onTriggered: root.sound = false
    }

    Process {
        running: Settings.visualizerFrom !== "off"
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: data => root.parse(data)
        }
    }
}
