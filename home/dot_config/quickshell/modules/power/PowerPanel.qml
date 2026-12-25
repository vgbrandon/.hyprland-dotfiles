import QtQuick
import Quickshell
import qs.components

PanelFrame {
    id: root

    signal done

    // Las acciones destructivas piden una segunda pulsación para confirmar.
    property string armed: ""
    readonly property var actions: [
        { id: "suspend", key: "s", label: "Suspender", short: "Pausa el equipo", glyph: "", confirm: false, command: ["systemctl", "suspend"] },
        { id: "logout", key: "c", label: "Cerrar sesión", short: "Cierra Hyprland", glyph: "", confirm: true, command: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
        { id: "reboot", key: "r", label: "Reiniciar", short: "Vuelve a encender", glyph: "", confirm: true, command: ["systemctl", "reboot"] },
        { id: "poweroff", key: "a", label: "Apagar", short: "Apaga el equipo", glyph: "", confirm: true, command: ["systemctl", "poweroff"] }
    ]

    panelWidth: 580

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

    Timer {
        id: disarm

        interval: 3000
        onTriggered: root.armed = ""
    }

    Row {
        Repeater {
            model: root.actions

            Item {
                id: cell

                required property var modelData
                readonly property bool isArmed: root.armed === modelData.id
                readonly property bool lit: cell.isArmed || hover.hovered

                width: (root.width - 2) / root.actions.length
                height: 96

                MonoText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 20
                    text: cell.modelData.glyph
                    color: cell.isArmed ? "#f7768e" : cell.lit ? "#7aa2f7" : "#ffffff"
                    font.pixelSize: 26
                }

                // La acción señalada o a medio confirmar lleva una línea bajo el texto.
                MonoText {
                    id: label

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 64
                    text: cell.isArmed ? "pulsa otra vez" : cell.modelData.label.toLowerCase()
                    color: cell.isArmed ? "#f7768e" : cell.lit ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 11

                    Rectangle {
                        visible: cell.lit
                        y: parent.height + 3
                        width: parent.width
                        height: 2
                        radius: 1
                        color: cell.isArmed ? "#f7768e" : "#7aa2f7"
                    }
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler { onTapped: root.run(cell.modelData) }
            }
        }
    }

    Sep {}

    Item {
        width: parent.width
        height: 32

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: root.armed !== "" ? "pulsa otra vez para confirmar" : "elige una acción · esc cancela"
            color: root.armed !== "" ? "#f7768e" : Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }
    }
}
