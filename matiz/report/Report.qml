pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Datos del informe: lo que cuenta `matiz explain` de la imagen elegida.
Singleton {
    id: root

    property string image: ""
    property var data: null
    property string error: ""
    // Lo que se dibuja: la imagen o, si es WebP, su copia en PNG (Qt no lo abre sin qt6-imageformats).
    property string picture: ""

    readonly property var scheme: data ? data.scheme : ({})
    readonly property color background: scheme.background ?? "#16161a"
    readonly property color sunken: scheme.sunken ?? "#0e0e11"
    readonly property color surface: scheme.surface ?? "#1f1f24"
    readonly property color border: scheme.border ?? "#3a3a42"
    readonly property color text: scheme.text ?? "#d6d6da"
    readonly property color dim: scheme.text_dim ?? "#acacb4"
    readonly property color faint: scheme.text_faint ?? "#6c6c74"
    readonly property color accent: scheme.accent ?? "#acacb4"

    readonly property var names: ({
        accent: "acento", secondary: "secundario", tertiary: "terciario",
        red: "rojo", orange: "naranja", yellow: "amarillo", green: "verde", cyan: "cian", blue: "azul", magenta: "magenta",
        sunken: "hundido", background: "fondo", surface: "superficie", surface_high: "elevada", border: "borde",
        text: "texto", text_dim: "texto tenue", comment: "comentario", text_faint: "adorno", code: "código (el más bajo)"
    })

    // La imagen solo cambia si matiz consigue leerla: si no, se queda la anterior y se ve el error.
    function load(path) {
        explain.running = false;
        explain.path = path;
        explain.command = ["matiz", "explain", "--", path];
        explain.running = true;
    }

    function choose() {
        const folder = image ? image.replace(/[^/]*$/, "") : Quickshell.env("HOME") + "/";
        chooser.command = ["zenity", "--file-selection", "--title=Elige una imagen", "--filename=" + folder, "--file-filter=Imágenes | *.jpg *.jpeg *.png *.webp *.gif"];
        chooser.running = true;
    }

    function localPath(url) {
        return decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
    }

    function number(value, decimals) {
        return value.toFixed(decimals).replace(".", ",");
    }

    onImageChanged: {
        picture = "";
        if (/\.webp$/i.test(image)) {
            convert.running = false;
            convert.command = ["ffmpeg", "-v", "error", "-y", "-i", image, "-vf", "scale=1600:-2", convert.output];
            convert.running = true;
        } else {
            picture = "file://" + image;
        }
    }

    Process {
        id: convert

        readonly property string output: Quickshell.cachePath("webp.png")

        onExited: code => {
            if (code === 0 && /\.webp$/i.test(root.image))
                root.picture = `file://${output}?${Date.now()}`;
        }
    }

    Process {
        id: chooser

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    root.load(text.trim());
            }
        }
    }

    Process {
        id: explain

        property string path: ""

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.data = JSON.parse(text);
                    root.image = explain.path;
                    root.error = "";
                } catch (e) {}
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text)
                    root.error = text.trim();
            }
        }
    }

    Process {
        running: true
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const shown = /image: (.+)/.exec(text);
                if (shown && !explain.path)
                    root.load(shown[1].trim());
            }
        }
    }
}
