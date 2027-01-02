pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // Más recientes primero: { nid, appName, desktopEntry, file, summary, body, icon, time (ms) }. Es un ListModel para poder animar altas y bajas.
    readonly property ListModel model: ListModel {}
    readonly property int count: model.count
    property int unread: 0
    // Las que siguen vivas en el servidor; la asigna shell.qml.
    property var live: null
    // No molestar: solo las críticas llegan a mostrarse como tarjeta.
    property bool dnd: false

    function add(n) {
        const name = n.appIcon !== "" ? n.appIcon : n.image.startsWith("image://icon/") ? n.image.substring(13) : "";
        const icon = name === "" ? "" : name.startsWith("color:") ? name : name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true);
        model.insert(0, { nid: n.id, appName: n.appName, desktopEntry: n.desktopEntry, file: NotificationActions.fileOf(n), summary: n.summary, body: n.body, icon: icon, time: Date.now() });
        if (model.count > 50)
            model.remove(50, model.count - 50);
        unread++;
    }

    function liveAt(index) {
        return live?.values.find(n => n.id === model.get(index).nid) ?? null;
    }

    function openAt(index) {
        const n = liveAt(index);
        const e = model.get(index);
        if (n)
            NotificationActions.open(n);
        else
            NotificationActions.openEntry({ file: e.file, desktopEntry: e.desktopEntry, appName: e.appName });
        model.remove(index);
    }

    function removeAt(index) {
        liveAt(index)?.dismiss();
        model.remove(index);
    }

    // Quita de una en una para que cada tarjeta se deslice fuera en cascada.
    function clear() {
        unread = 0;
        if (model.count > 0)
            clearing.start();
    }

    Timer {
        id: clearing

        interval: 45
        repeat: true
        onTriggered: {
            if (root.model.count > 0)
                root.model.remove(0);
            else
                stop();
        }
    }
}
