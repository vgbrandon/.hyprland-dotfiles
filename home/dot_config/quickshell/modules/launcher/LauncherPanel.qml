import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    signal closeRequested
    signal wallpaperRequested

    // query es la base de la búsqueda; typed, lo que hay en el campo (que Tab puede completar sin cambiar la base).
    property string query: ""
    property string typed: ""
    property int current: 0
    property bool cycled: false
    property bool completing: false
    property string lastId: ""

    // Acciones propias del shell, con la misma forma que una entrada de aplicación.
    readonly property var actions: [
        {
            id: "action:wallpaper",
            name: "Cambiar fondo de pantalla",
            genericName: "Wallpaper",
            keywords: ["fondo", "wallpaper", "pantalla", "cambiar fondo", "background"],
            icon: "",
            glyph: "\uf03e",
            action: true,
            execute: () => root.wallpaperRequested()
        }
    ]
    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay).concat(actions)
    readonly property var lastEntry: lastId === "" ? null : (apps.find(e => e.id === lastId) ?? null)
    readonly property var results: {
        if (query === "")
            return [];
        const q = query.trim().toLowerCase();
        // Un espacio solo lista todas las apps para recorrerlas con Tab.
        const list = q === "" ? apps.slice() : apps.filter(e => e.name.toLowerCase().includes(q)
            || (e.genericName || "").toLowerCase().includes(q)
            || (e.keywords || []).join(" ").toLowerCase().includes(q));
        // Primero las que empiezan por lo escrito, y entre ellas la última usada.
        return list.sort((a, b) => {
            const aStarts = a.name.toLowerCase().startsWith(q);
            const bStarts = b.name.toLowerCase().startsWith(q);
            if (aStarts !== bStarts)
                return aStarts ? -1 : 1;
            if ((a.id === lastId) !== (b.id === lastId))
                return a.id === lastId ? -1 : 1;
            return a.name.localeCompare(b.name);
        });
    }
    // Con el campo vacío se propone la última app abierta.
    readonly property var match: query === "" ? lastEntry : (results.length > 0 ? results[Math.min(current, results.length - 1)] : null)
    // Solo se autocompleta si el nombre empieza por lo escrito.
    readonly property string ghost: {
        if (!match || !match.name.toLowerCase().startsWith(typed.toLowerCase()))
            return "";
        return match.name.slice(typed.length);
    }

    function complete(name) {
        completing = true;
        input.text = name;
        input.cursorPosition = name.length;
        completing = false;
    }

    // Primer Tab: completa la sugerencia; los siguientes, pasan a la otra coincidencia.
    function step(delta) {
        const n = results.length;
        if (!match)
            return;
        if (delta > 0 && !cycled && typed !== match.name) {
            cycled = true;
        } else if (n > 0) {
            cycled = true;
            current = (current + delta + n) % n;
        }
        complete(match.name);
    }

    function reset() {
        query = "";
        typed = "";
        cycled = false;
        current = 0;
        input.text = "";
        input.forceActiveFocus();
    }

    function launchMatch() {
        if (!match)
            return;
        lastFile.setText(match.id);
        lastId = match.id;
        match.execute();
        closeRequested();
    }

    FileView {
        id: lastFile

        path: Quickshell.statePath("launcher-last")
        onLoaded: root.lastId = text().trim()
    }

    implicitWidth: 520
    implicitHeight: frame.height + 20
    radius: HyprGaps.rounding
    color: "#1a1b26"

    ClippingRectangle {
        id: frame

        x: 10
        y: 10
        width: parent.width - 20
        height: 44
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Item {
            anchors.fill: parent
            anchors.margins: 1

            Text {
                // El glifo trae holgura interna a la izquierda: se compensa para centrarlo.
                x: -2
                width: 55
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "\uf002"
                color: Qt.rgba(1, 1, 1, 0.55)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
            }

            Rectangle {
                x: 55
                width: 1
                height: parent.height
                color: Qt.rgba(1, 1, 1, 0.07)
            }

            Rectangle {
                x: parent.width - 56
                width: 1
                height: parent.height
                color: Qt.rgba(1, 1, 1, 0.07)
            }

        TextInput {
            id: input

            anchors.left: parent.left
            anchors.leftMargin: 71
            anchors.right: parent.right
            anchors.rightMargin: 72
            anchors.verticalCenter: parent.verticalCenter
            color: "#ffffff"
            selectionColor: Qt.rgba(1, 1, 1, 0.25)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 16
            clip: true
            onTextChanged: {
                root.typed = text;
                if (!root.completing) {
                    root.query = text;
                    root.current = 0;
                    root.cycled = false;
                }
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Down) {
                    root.step(1);
                } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up) {
                    root.step(-1);
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.launchMatch();
                } else if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                } else {
                    return;
                }
                event.accepted = true;
            }

            // El resto del nombre, tenue, justo tras lo escrito.
            Text {
                x: input.contentWidth
                anchors.verticalCenter: parent.verticalCenter
                text: root.ghost
                color: Qt.rgba(1, 1, 1, 0.3)
                font: input.font
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === "" && !root.match
                text: "Buscar aplicaciones…"
                color: Qt.rgba(1, 1, 1, 0.4)
                font: input.font
            }
        }

        Item {
            id: slot

            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28

            IconImage {
                anchors.centerIn: parent
                implicitSize: 28
                source: root.match && !root.match.glyph ? Quickshell.iconPath(root.match.icon, true) : ""
                opacity: root.match && !root.match.glyph ? 1 : 0
                scale: root.match && !root.match.glyph ? 1 : 0.6

                Behavior on opacity { NumberAnimation { duration: 140 } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            }

            Text {
                anchors.centerIn: parent
                text: root.match && root.match.glyph ? root.match.glyph : ""
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 24
                opacity: root.match && root.match.glyph ? 1 : 0
                scale: root.match && root.match.glyph ? 1 : 0.6

                Behavior on opacity { NumberAnimation { duration: 140 } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            }
        }
        }
    }
}
