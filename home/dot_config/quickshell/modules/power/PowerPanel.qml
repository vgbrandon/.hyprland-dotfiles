import QtQuick
import Quickshell
import qs.components
import qs.services

// Acciones de energía en columna, o en fila si salen de arriba o abajo; el fondo es el propio marco.
Item {
    id: root

    signal done

    property string from: "right"

    // Las acciones destructivas piden una segunda pulsación para confirmar.
    property string armed: ""
    readonly property var actions: [
        { id: "lock", key: "b", label: "Bloquear", short: "Bloquea la sesión", glyph: "\udb80\udf41", confirm: false, command: ["qs", "ipc", "call", "lock", "lock"] },
        { id: "suspend", key: "s", label: "Suspender", short: "Pausa el equipo", glyph: "\uf186", confirm: false, command: ["systemctl", "suspend"] },
        { id: "logout", key: "c", label: "Cerrar sesión", short: "Cierra Hyprland", glyph: "\uf08b", confirm: true, command: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
        { id: "reboot", key: "r", label: "Reiniciar", short: "Vuelve a encender", glyph: "\uf021", confirm: true, command: ["systemctl", "reboot"] },
        { id: "poweroff", key: "a", label: "Apagar", short: "Apaga el equipo", glyph: "\uf011", confirm: true, command: ["systemctl", "poweroff"] }
    ]

    function run(action) {
        if (action.confirm && armed !== action.id) {
            armed = action.id;
            disarm.restart();
            return;
        }
        armed = "";
        Quickshell.execDetached(action.command);
        done();
    }

    focus: true
    Keys.onPressed: event => {
        const action = actions.find(a => a.key === event.text.toLowerCase());
        if (action)
            run(action);
    }

    // En los bordes de arriba y abajo la lista se tiende en fila.
    readonly property bool horizontal: from === "top" || from === "bottom"

    implicitWidth: list.width + 2
    implicitHeight: list.height + 2

    Timer {
        id: disarm

        interval: 3000
        onTriggered: root.armed = ""
    }

    Grid {
        id: list

        x: 1
        y: 1
        columns: root.horizontal ? root.actions.length : 1

        Repeater {
            model: root.actions

            Item {
                id: row

                required property var modelData
                readonly property bool isArmed: root.armed === modelData.id
                readonly property bool lit: isArmed || hover.hovered

                width: 96
                height: root.horizontal ? 90 : 104

                MonoText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.horizontal ? 18 : 24
                    text: row.modelData.glyph
                    color: row.isArmed ? Theme.red : row.lit ? Theme.accent : Theme.text
                    font.pixelSize: 24
                }

                MonoText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.horizontal ? 58 : 68
                    // La letra del atajo va resaltada dentro del nombre.
                    textFormat: Text.StyledText
                    text: row.isArmed ? "pulsa otra vez" : "<font color='" + Theme.accent + "'>" + row.modelData.key + "</font>" + row.modelData.label.toLowerCase().slice(1)
                    color: row.isArmed ? Theme.red : Theme.fg(0.45)
                    font.pixelSize: 10
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler { onTapped: root.run(row.modelData) }
            }
        }
    }
}
