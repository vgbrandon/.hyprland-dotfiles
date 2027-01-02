pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Colores del shell. Los genera matiz a partir del fondo; sin paleta valen los de siempre.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.local/state/matiz"

    readonly property var defaults: ({
        background: "#1a1b26",
        sunken: "#0f1017",
        surface: "#212230",
        surface_high: "#2a2b3a",
        text: "#ffffff",
        accent: "#7aa2f7",
        accent_dim: "#34478a",
        secondary: "#bb9af7",
        red: "#f7768e",
        orange: "#ffb86c",
        yellow: "#e0af68",
        green: "#9ece6a",
        cyan: "#7dcfff",
        magenta: "#bb9af7"
    })
    property var palette: ({})
    // Imagen que espera a que termine la generación en curso.
    property string pending: ""

    property color background: pick("background")
    property color sunken: pick("sunken")
    property color surface: pick("surface")
    property color surfaceHigh: pick("surface_high")
    property color text: pick("text")
    property color accent: pick("accent")
    property color accentDim: pick("accent_dim")
    property color secondary: pick("secondary")
    property color red: pick("red")
    property color orange: pick("orange")
    property color yellow: pick("yellow")
    property color green: pick("green")
    property color cyan: pick("cyan")
    property color magenta: pick("magenta")

    component Fade: ColorAnimation {
        duration: 1000
        easing.type: Easing.InOutQuad
    }

    Behavior on background { Fade {} }
    Behavior on sunken { Fade {} }
    Behavior on surface { Fade {} }
    Behavior on surfaceHigh { Fade {} }
    Behavior on text { Fade {} }
    Behavior on accent { Fade {} }
    Behavior on accentDim { Fade {} }
    Behavior on secondary { Fade {} }
    Behavior on red { Fade {} }
    Behavior on orange { Fade {} }
    Behavior on yellow { Fade {} }
    Behavior on green { Fade {} }
    Behavior on cyan { Fade {} }
    Behavior on magenta { Fade {} }

    function pick(role) {
        const value = palette[role];
        return /^#[0-9a-f]{6}$/i.test(value) ? value : defaults[role];
    }

    // Texto atenuado, líneas y realces: el color del texto con transparencia.
    function fg(opacity) {
        return Qt.alpha(text, opacity);
    }

    function tint(opacity) {
        return Qt.alpha(accent, opacity);
    }

    function generate(image) {
        if (generator.running) {
            pending = image;
            return;
        }
        generator.command = ["matiz", "apply", "--", image];
        generator.running = true;
    }

    function reset() {
        file.setText("{}");
    }

    Process {
        id: generator

        onExited: {
            file.reload();
            const next = root.pending;
            root.pending = "";
            if (next)
                root.generate(next);
        }
    }

    FileView {
        id: file

        path: root.dir + "/palette.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.palette = JSON.parse(text());
            } catch (e) {}
        }
    }

    IpcHandler {
        target: "theme"

        function generate(image: string): void {
            root.generate(image);
        }

        function reset(): void {
            root.reset();
        }
    }
}
