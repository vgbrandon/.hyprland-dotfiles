pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Cada elemento: { name, from, to, aur }
    property var list: []
    property bool checking: false
    property string error: ""
    readonly property int count: list.length
    // 0 sin pendientes; sube con la cantidad hasta 1 a partir de 20.
    readonly property real urgency: count === 0 ? 0 : 0.25 + 0.75 * Math.min(count / 20, 1)

    function refresh() {
        if (checker.running)
            return;
        error = "";
        checking = true;
        checker.running = true;
    }

    // Terminal flotante vía Hyprland (igual que SUPER+SHIFT+T). Sin comillas simples: va dentro de una cadena de hyprctl.
    // Al terminar avisa a la shell para volver a buscar.
    function upgrade() {
        const script = "paru -Syu; qs ipc call updates refresh; echo; echo Pulsa una tecla para cerrar; read -n1 -rs";
        const cmd = `kitty --title "Actualizar paquetes" bash -c "${script}"`;
        Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.exec_cmd([[${cmd}]], { float = true, size = "900 550", center = true })`]);
    }

    // checkupdates (pacman-contrib) consulta una copia de la base de datos: no necesita root ni toca el sistema.
    Process {
        id: checker

        command: ["sh", "-c", "if command -v checkupdates >/dev/null; then checkupdates; else echo FALTA; fi; echo '---AUR---'; paru -Qua 2>/dev/null; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.checking = false;
                // Sin pacman-contrib se siguen mostrando los del AUR.
                root.error = text.includes("FALTA\n") ? "Falta pacman-contrib" : "";
                const items = [];
                let aur = false;
                for (const line of text.split("\n")) {
                    if (line === "---AUR---") {
                        aur = true;
                        continue;
                    }
                    const m = line.match(/^(\S+) (\S+) -> (\S+)$/);
                    if (m)
                        items.push({ name: m[1], from: m[2], to: m[3], aur: aur });
                }
                items.sort((a, b) => a.aur - b.aur || a.name.localeCompare(b.name));
                root.list = items;
            }
        }
    }

    Timer {
        interval: 30 * 60 * 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
