pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Entradas de Bitwarden vía rbw. La contraseña maestra se escribe en el panel y llega a rbw por pinentry-quickshell.
Singleton {
    id: root

    // checking, locked, setup (sin sesión), ready.
    property string state: "checking"
    property var entries: []
    property string query: ""
    property bool busy: false
    property bool failed: false
    property string email: ""
    property string loginError: ""
    property string status: ""
    property string pendingPassword: ""
    property bool needKey: false
    property string runMode: "unlock"

    readonly property string handoff: Quickshell.env("XDG_RUNTIME_DIR") + "/rbw-panel-pass"
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        const list = q === "" ? entries : entries.filter(e => e.name.toLowerCase().includes(q) || e.user.toLowerCase().includes(q));
        return list.slice(0, 50);
    }

    function refresh() {
        // Con el formulario de la clave de API abierto no se toca el estado: el usuario puede cerrar el panel para consultar la web.
        if (needKey)
            return;
        if (email === "")
            mailReader.running = true;
        failed = false;
        state = "checking";
        probe.running = true;
    }

    Process {
        id: mailReader

        command: ["rbw", "config", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.email = JSON.parse(text).email || "";
                } catch (e) {}
            }
        }
    }

    // El agente de rbw ya guarda la sesión: sin desbloquear, `rbw unlocked` falla.
    Process {
        id: probe

        command: ["rbw", "unlocked"]
        onExited: code => {
            if (code === 0) {
                root.state = "ready";
                lister.running = true;
            } else {
                root.state = "locked";
            }
        }
    }

    // Las claves viajan por stdin hacia el archivo que lee pinentry-quickshell, una por línea y en el orden en que rbw las pide.
    function run(mode, lines, script, args) {
        if (busy)
            return;
        busy = true;
        failed = false;
        loginError = "";
        writer.stdinEnabled = true;
        runMode = mode;
        opener.command = ["sh", "-c", "rm -f \"$XDG_RUNTIME_DIR/rbw-panel-pass.used\"; " + script + "; code=$?; rm -f \"$XDG_RUNTIME_DIR/rbw-panel-pass\"; exit $code", "sh"].concat(args);
        writer.running = true;
        writer.write(lines.join("\n") + "\n");
        writer.stdinEnabled = false;
    }

    function unlock(password) {
        if (password !== "")
            run("unlock", [password], "rbw unlock", []);
    }

    // Primero se intenta el login normal; si Bitwarden rechaza el dispositivo (400) o rbw dice que no está
    // registrado, el panel pide client_id y client_secret y se repite el login con la misma contraseña.
    function login(mail, password) {
        if ([mail, password].includes(""))
            return;
        pendingPassword = password;
        status = "iniciando sesión…";
        run("login", [password, password],
            "rbw config set email \"$1\" && rbw config set pinentry pinentry-quickshell && rbw login && rbw sync",
            [mail]);
    }

    function submitKey(clientId, clientSecret) {
        if ([clientId, clientSecret].includes("") || pendingPassword === "")
            return;
        status = "registrando el dispositivo…";
        run("key", [clientId, clientSecret, pendingPassword, pendingPassword], "rbw register && rbw login && rbw sync", []);
    }

    function cancelKey() {
        needKey = false;
        pendingPassword = "";
        loginError = "";
    }

    function lock() {
        quiet.after = "refresh";
        quiet.command = ["rbw", "lock"];
        quiet.running = true;
    }

    // `rbw unlocked` falla igual con la sesión cerrada que con la bóveda bloqueada: tras salir se va directo al formulario.
    function logout() {
        quiet.after = "setup";
        quiet.command = ["sh", "-c", "rbw lock; rbw purge; rbw stop-agent; rbw config unset email"];
        quiet.running = true;
    }

    Process {
        id: quiet

        property string after: "refresh"

        onExited: {
            root.entries = [];
            root.loginError = "";
            if (after === "setup") {
                root.email = "";
                root.needKey = false;
                root.pendingPassword = "";
                root.state = "setup";
            } else {
                root.refresh();
            }
        }
    }

    Process {
        id: writer

        stdinEnabled: true
        command: ["sh", "-c", "umask 077; cat > \"$XDG_RUNTIME_DIR/rbw-panel-pass\""]
        onExited: opener.running = true
    }

    Process {
        id: opener

        stderr: StdioCollector {
            id: openErr
        }
        onExited: code => {
            root.busy = false;
            if (code === 0) {
                root.pendingPassword = "";
                root.needKey = false;
                root.refresh();
            } else if (root.runMode === "login" && /not yet been registered|returned error: 400/i.test(openErr.text)) {
                root.needKey = true;
            } else if (root.runMode === "login" || root.runMode === "key") {
                const lines = openErr.text.trim().split("\n");
                const last = lines[lines.length - 1];
                root.loginError = /pinentry cancelled/i.test(last) ? "correo o contraseña incorrectos" : last || "no se pudo iniciar sesión";
                if (root.runMode === "login")
                    root.pendingPassword = "";
            } else if (/not logged in|failed to find config|register|login/i.test(openErr.text)) {
                root.state = "setup";
            } else {
                root.failed = true;
            }
        }
    }

    // «accounts.google.com» → «google»; el resto del nombre se deja igual.
    function shortName(name) {
        const second = ["com", "co", "org", "net", "gov", "edu", "ac"];
        return name.split(" ").map(word => {
            if (!/^[a-z0-9-]+(\.[a-z0-9-]+)+$/i.test(word) || !/^[a-z]{2,}$/i.test(word.split(".").pop()))
                return word;
            const parts = word.toLowerCase().split(".");
            const n = parts.length;
            if (n >= 3 && parts[n - 1].length === 2 && second.includes(parts[n - 2]))
                return parts[n - 3];
            return parts[n - 2];
        }).join(" ");
    }

    Process {
        id: lister

        command: ["rbw", "list", "--raw"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try {
                    list = JSON.parse(text);
                } catch (e) {}
                root.entries = list.map(e => {
                    const match = /^[a-z][a-z0-9+.-]*:\/\/([^/:?#]+)/i.exec((e.uris && e.uris[0]) || "");
                    const host = match ? match[1].toLowerCase().replace(/^www\./, "") : "";
                    return { id: e.id, name: e.name ?? "", label: root.shortName(e.name ?? ""), user: e.user ?? "", host: /^[a-z0-9.-]+$/.test(host) ? host : "" };
                }).sort((a, b) => a.name.localeCompare(b.name));
                const hosts = [...new Set(root.entries.map(e => e.host).filter(h => h !== ""))];
                if (hosts.length > 0) {
                    iconFetcher.command = ["bitwarden-icons"].concat(hosts);
                    iconFetcher.running = true;
                }
            }
        }
    }

    // Iconos de los sitios: se piden al servicio de iconos de Bitwarden (recibe solo el dominio) y se cachean.
    readonly property string iconDir: Quickshell.env("HOME") + "/.cache/quickshell/bitwarden-icons"
    property var icons: ({})
    Process {
        id: iconFetcher

        stdout: SplitParser {
            onRead: host => {
                const map = Object.assign({}, root.icons);
                map[host] = "file://" + root.iconDir + "/" + host + ".png";
                root.icons = map;
            }
        }
    }

    // Detalle de una entrada. La contraseña no se guarda aquí: solo se pide con reveal() y se olvida al salir.
    property var detail: null
    property string revealed: ""

    function openDetail(entry) {
        revealed = "";
        detail = { id: entry.id, name: entry.name, label: entry.label, user: entry.user, uris: [], notes: "", folder: "", hasTotp: false, loading: true };
        detailProc.command = ["rbw", "get", "--raw", entry.id];
        detailProc.running = true;
    }

    function closeDetail() {
        detail = null;
        revealed = "";
    }

    function reveal() {
        if (detail) {
            revealProc.command = ["rbw", "get", "--field", "password", detail.id];
            revealProc.running = true;
        }
    }

    Process {
        id: detailProc

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const e = JSON.parse(text);
                    if (!root.detail || root.detail.id !== e.id)
                        return;
                    const data = e.data ?? {};
                    root.detail = {
                        id: e.id,
                        name: e.name ?? "",
                        label: root.detail.label,
                        user: data.username ?? "",
                        uris: (data.uris ?? []).map(u => u.uri).filter(u => u),
                        notes: e.notes ?? "",
                        folder: e.folder ?? "",
                        hasTotp: !!data.totp,
                        loading: false
                    };
                } catch (err) {
                    if (root.detail)
                        root.detail = Object.assign({}, root.detail, { loading: false });
                }
            }
        }
    }

    Process {
        id: revealProc

        stdout: StdioCollector {
            onStreamFinished: root.revealed = text.replace(/\n$/, "")
        }
    }

    function copyText(value) {
        copier.command = ["sh", "-c", "printf %s \"$1\" | wl-copy; (sleep 30; wl-copy --clear) >/dev/null 2>&1 &", "sh", value];
        copier.running = true;
    }

    function copyTotp(entry) {
        copier.command = ["sh", "-c", "v=$(rbw code \"$1\") || exit 1; printf %s \"$v\" | wl-copy; (sleep 30; wl-copy --clear) >/dev/null 2>&1 &", "sh", entry.id];
        copier.running = true;
    }

    // Copia la contraseña (o el usuario) y la borra del portapapeles a los 30 s.
    function copy(entry, field) {
        copier.command = ["sh", "-c", "v=$(rbw get --field \"$1\" \"$2\") || exit 1; printf %s \"$v\" | wl-copy; (sleep 30; wl-copy --clear) >/dev/null 2>&1 &", "sh", field, entry.id];
        copier.running = true;
    }

    Process {
        id: copier
    }
}
