import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick.Shapes
import qs.components
import qs.services

Rectangle {
    id: root

    signal closeRequested
    signal wallpaperRequested
    signal screenshotRequested
    signal settingsRequested

    // Pegado al borde de la pantalla, fusionado con el marco: por arriba si es true, por abajo si no.
    property bool fromTop: false
    readonly property real fillet: 10
    // Grosor del borde del que cuelga (marco o barra); si es la barra, el lanzador empieza justo donde ella acaba.
    property real ring: Settings.frame
    property bool onBar: false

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
        },
        {
            id: "action:screenshot",
            name: "Captura de pantalla",
            genericName: "Screenshot",
            keywords: ["captura", "pantallazo", "screenshot", "screen", "recortar", "imprimir"],
            icon: "",
            glyph: "\uf030",
            action: true,
            execute: () => root.screenshotRequested()
        },
        {
            id: "action:settings",
            name: "Ajustes",
            genericName: "Settings",
            keywords: ["ajustes", "configuración", "configuracion", "settings", "preferencias", "barra"],
            icon: "",
            glyph: "\uf013",
            action: true,
            execute: () => root.settingsRequested()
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
    implicitHeight: 42
    topLeftRadius: fromTop ? 0 : fillet
    topRightRadius: fromTop ? 0 : fillet
    bottomLeftRadius: fromTop ? fillet : 0
    bottomRightRadius: fromTop ? fillet : 0
    color: "#1a1b26"

    // Curvas cóncavas donde el lanzador se une al aro del marco.
    Shape {
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "#1a1b26"
            strokeWidth: -1

            PathSvg {
                path: {
                    const r = root.fillet, w = root.width;
                    const b = root.onBar ? (root.fromTop ? 0 : root.height) : (root.fromTop ? root.ring : root.height - root.ring);
                    const d = root.fromTop ? 1 : -1;
                    return `M0,${b} L${-r},${b} A${r},${r} 0 0 ${root.fromTop ? 1 : 0} 0,${b + d * r} Z `
                        + `M${w},${b} L${w + r},${b} A${r},${r} 0 0 ${root.fromTop ? 0 : 1} ${w},${b + d * r} Z`;
                }
            }
        }
    }

    MonoText {
        x: 20
        anchors.verticalCenter: parent.verticalCenter
        text: "›"
        color: "#7aa2f7"
        font.pixelSize: 18
    }

    TextInput {
        id: input

        anchors.left: parent.left
        anchors.leftMargin: 44
        anchors.right: parent.right
        anchors.rightMargin: 100
        anchors.verticalCenter: parent.verticalCenter
        color: "#ffffff"
        selectionColor: Qt.rgba(1, 1, 1, 0.25)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 15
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
            color: Qt.rgba(1, 1, 1, 0.28)
            font: input.font
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === "" && !root.match
            text: "buscar aplicaciones…"
            color: Qt.rgba(1, 1, 1, 0.35)
            font: input.font
        }
    }

    // Pista de que Tab completa la sugerencia.
    MonoText {
        anchors.right: parent.right
        anchors.rightMargin: 62
        anchors.verticalCenter: parent.verticalCenter
        visible: root.ghost !== ""
        text: "tab"
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 11
    }

    Item {
        id: slot

        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24

        IconImage {
            anchors.centerIn: parent
            implicitSize: 24
            source: root.match && !root.match.glyph ? Quickshell.iconPath(root.match.icon, true) : ""
            opacity: root.match && !root.match.glyph ? 1 : 0
            scale: root.match && !root.match.glyph ? 1 : 0.6

            Behavior on opacity { NumberAnimation { duration: 140 } }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        }

        MonoText {
            anchors.centerIn: parent
            text: root.match && root.match.glyph ? root.match.glyph : ""
            color: "#7aa2f7"
            font.pixelSize: 20
            opacity: root.match && root.match.glyph ? 1 : 0
            scale: root.match && root.match.glyph ? 1 : 0.6

            Behavior on opacity { NumberAnimation { duration: 140 } }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        }
    }
}
