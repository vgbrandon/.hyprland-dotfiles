import QtQuick
import Quickshell
import qs.components
import qs.services

// Lista vertical pegada a un borde de la pantalla, fusionada con el marco.
Rectangle {
    id: root

    signal done

    // Borde de la pantalla al que está pegada y si ese borde lo ocupa la barra.
    property string from: "right"
    property bool onBar: false
    readonly property real fillet: 10

    // Las acciones destructivas piden una segunda pulsación para confirmar.
    property string armed: ""
    readonly property var actions: [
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

    // Atajos de teclado; el padre reenvía las teclas con Keys.forwardTo.
    Keys.onPressed: event => {
        const action = actions.find(a => a.key === event.text.toLowerCase());
        if (action)
            run(action);
    }

    // En los bordes de arriba y abajo la lista se tiende en fila.
    readonly property bool horizontal: from === "top" || from === "bottom"

    implicitWidth: list.width + 2
    implicitHeight: list.height + 2
    color: "#1a1b26"
    topLeftRadius: from === "top" || from === "left" ? 0 : fillet
    topRightRadius: from === "top" || from === "right" ? 0 : fillet
    bottomLeftRadius: from === "bottom" || from === "left" ? 0 : fillet
    bottomRightRadius: from === "bottom" || from === "right" ? 0 : fillet

    EdgeFillets {
        side: root.from
        ring: root.onBar ? 0 : Settings.frame
        radius: root.fillet
    }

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

                width: root.horizontal ? 96 : 86
                height: root.horizontal ? 90 : 104

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(1, 1, 1, 0.05)
                    opacity: row.lit ? 1 : 0

                    Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }

                MonoText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.horizontal ? 18 : 24
                    text: row.modelData.glyph
                    color: row.isArmed ? "#f7768e" : row.lit ? "#7aa2f7" : "#ffffff"
                    font.pixelSize: 24
                }

                MonoText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.horizontal ? 58 : 68
                    // La letra del atajo va resaltada dentro del nombre.
                    textFormat: Text.StyledText
                    text: row.isArmed ? "pulsa otra vez" : "<font color='#7aa2f7'>" + row.modelData.key + "</font>" + row.modelData.label.toLowerCase().slice(1)
                    color: row.isArmed ? "#f7768e" : row.lit ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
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
