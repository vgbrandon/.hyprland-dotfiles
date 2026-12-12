pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // Más recientes primero: { appName, summary, body, icon, time (ms) }. Es un ListModel para poder animar altas y bajas.
    readonly property ListModel model: ListModel {}
    readonly property int count: model.count
    property int unread: 0
    // No molestar: solo las críticas llegan a mostrarse como tarjeta.
    property bool dnd: false

    function add(n) {
        const name = n.appIcon !== "" ? n.appIcon : n.image.startsWith("image://icon/") ? n.image.substring(13) : "";
        const icon = name === "" ? "" : name.startsWith("color:") ? name : name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true);
        model.insert(0, { appName: n.appName, summary: n.summary, body: n.body, icon: icon, time: Date.now() });
        if (model.count > 50)
            model.remove(50, model.count - 50);
        unread++;
    }

    function removeAt(index) {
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
