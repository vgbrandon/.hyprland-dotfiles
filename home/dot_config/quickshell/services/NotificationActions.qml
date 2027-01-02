pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Qué se abre al pulsar una notificación: la acción de la app, el archivo que adjunta o la propia app.
Singleton {
    id: root

    property var pending: []

    // «x-kde-urls» es el hint que usan las apps para adjuntar archivos; solo se aceptan locales.
    function fileOf(n) {
        const urls = n.hints["x-kde-urls"];
        const url = urls ? String(urls[0] ?? "") : "";
        return url.startsWith("file://") ? url : "";
    }

    function open(n) {
        const main = n.actions.find(a => a.identifier === "default");
        const entry = { file: fileOf(n), desktopEntry: n.desktopEntry, appName: n.appName };
        if (main) {
            main.invoke();
            focusApp(entry);
        } else {
            n.dismiss();
            openEntry(entry);
        }
    }

    // Para las del historial que la app ya ha cerrado: su acción ya no se puede invocar.
    function openEntry(entry) {
        if (entry.file !== "")
            Quickshell.execDetached(["uwsm", "app", "--", "xdg-open", entry.file]);
        else if (!focusApp(entry))
            desktopOf(entry)?.execute();
    }

    function desktopOf(entry) {
        const name = entry.desktopEntry || entry.appName;
        return name === "" ? null : DesktopEntries.heuristicLookup(name);
    }

    function windowsOf(names) {
        return Hyprland.toplevels.values.filter(t => names.includes(t.wayland?.appId.toLowerCase()));
    }

    function focusApp(entry) {
        const names = [entry.desktopEntry, entry.appName, desktopOf(entry)?.startupClass ?? ""].filter(s => s !== "").map(s => s.toLowerCase());
        if (windowsOf(names).length === 0)
            return false;
        pending = names;
        focusTimer.restart();
        return true;
    }

    // Hyprland no da el foco a quien lo pide, solo marca la ventana como urgente: se espera a esa marca
    // para acertar cuando la app tiene varias ventanas.
    Timer {
        id: focusTimer

        interval: 150
        onTriggered: {
            const windows = root.windowsOf(root.pending);
            const target = windows.find(t => t.urgent) ?? (windows.some(t => t.activated) ? null : windows[0]);
            if (target)
                Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${target.address}" })`);
        }
    }
}
