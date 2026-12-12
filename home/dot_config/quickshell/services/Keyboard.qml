pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    // Mismo orden que kb_layout en Hyprland.
    readonly property var layouts: [
        { id: "engrammer", label: "Engrammer", short: "ENGR" },
        { id: "us", label: "US", short: "US" }
    ]
    property int index: 0
    readonly property var current: layouts[index] ?? layouts[0]
    // id de distribución -> { CODIGO: [sin shift, con shift] }
    property var maps: ({})

    readonly property var symbols: ({
        grave: "`", asciitilde: "~", exclam: "!", at: "@", numbersign: "#", dollar: "$", percent: "%", asciicircum: "^",
        ampersand: "&", asterisk: "*", parenleft: "(", parenright: ")", minus: "-", underscore: "_", equal: "=", plus: "+",
        bracketleft: "[", braceleft: "{", bracketright: "]", braceright: "}", backslash: "\\", bar: "|", semicolon: ";",
        colon: ":", apostrophe: "'", quotedbl: "\"", comma: ",", less: "<", period: ".", greater: ">", slash: "/", question: "?"
    })

    function refresh() {
        reader.running = true;
    }

    function select(i) {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(i)]);
    }

    function next() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
    }

    function glyph(name) {
        return symbols[name] ?? (name.length === 1 ? name : "");
    }

    // Lee las teclas de la salida de `xkbcli compile-keymap`.
    function parse(text) {
        const result = {};
        let layout = "";
        for (const line of text.split("\n")) {
            if (line.startsWith("##")) {
                layout = line.substring(2).trim();
                result[layout] = {};
                continue;
            }
            const m = line.match(/key <(\w+)>\s*\{[^\[]*\[\s*([^\]]*?)\s*\]/);
            if (m && layout !== "") {
                const parts = m[2].split(",").map(s => s.trim());
                result[layout][m[1]] = [glyph(parts[0]), glyph(parts[1] ?? "")];
            }
        }
        return result;
    }

    Process {
        id: reader

        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const main = JSON.parse(text).keyboards.find(k => k.main);
                if (main)
                    root.index = main.active_layout_index;
            }
        }
    }

    Process {
        id: keymaps

        running: true
        command: ["sh", "-c", "for l in " + root.layouts.map(l => l.id).join(" ") + "; do echo \"##$l\"; xkbcli compile-keymap --layout \"$l\" 2>/dev/null; done"]
        stdout: StdioCollector {
            onStreamFinished: root.maps = root.parse(text)
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activelayout" || event.name === "configreloaded")
                root.refresh();
        }
    }
}
