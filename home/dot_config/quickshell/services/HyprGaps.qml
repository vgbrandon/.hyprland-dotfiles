pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    property int top: 0
    property int right: 0
    property int left: 0
    property int bottom: 0
    property int inner: 0
    property int rounding: 0

    function refresh() {
        gapsProc.running = true;
        innerProc.running = true;
        roundingProc.running = true;
    }

    Process {
        id: gapsProc
        running: true
        command: ["hyprctl", "getoption", "general:gaps_out", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                // "arriba derecha abajo izquierda", como CSS.
                const css = JSON.parse(text).css.split(" ").map(Number);
                root.top = css[0];
                root.right = css[1];
                root.bottom = css[2];
                root.left = css[3];
            }
        }
    }

    Process {
        id: innerProc
        running: true
        command: ["hyprctl", "getoption", "general:gaps_in", "-j"]

        stdout: StdioCollector {
            onStreamFinished: root.inner = JSON.parse(text).css.split(" ").map(Number)[0]
        }
    }

    Process {
        id: roundingProc
        running: true
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]

        stdout: StdioCollector {
            onStreamFinished: root.rounding = JSON.parse(text).int
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.refresh();
        }
    }
}
