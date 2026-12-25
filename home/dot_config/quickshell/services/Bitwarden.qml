pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Entradas de Bitwarden vía rbw. rbw desbloquea por sí solo con pinentry-quickshell cuando hace falta.
Singleton {
    id: root

    property var entries: []
    property string query: ""
    property bool loading: false
    property string error: ""

    readonly property var shown: {
        const q = query.trim().toLowerCase();
        const list = q === "" ? entries : entries.filter(e => e.name.toLowerCase().includes(q) || e.user.toLowerCase().includes(q));
        return list.slice(0, 50);
    }

    function refresh() {
        if (loading)
            return;
        loading = true;
        error = "";
        lister.running = true;
    }

    // Copia la contraseña (o el usuario) y la borra del portapapeles a los 30 s.
    function copy(entry, field) {
        copier.command = ["sh", "-c", "v=$(rbw get --field \"$1\" \"$2\") || exit 1; printf %s \"$v\" | wl-copy; (sleep 30; wl-copy --clear) >/dev/null 2>&1 &", "sh", field, entry.id];
        copier.running = true;
    }

    Process {
        id: lister

        command: ["rbw", "list", "--fields", "id,name,user"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l !== "").map(l => {
                    const f = l.split("\t");
                    return { id: f[0], name: f[1] ?? "", user: f[2] ?? "" };
                }).sort((a, b) => a.name.localeCompare(b.name));
                root.loading = false;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "")
                    return;
                root.loading = false;
                root.error = /not logged in|config|register|login/i.test(text) ? "setup" : "locked";
            }
        }
    }

    Process {
        id: copier
    }
}
