import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    signal done

    readonly property int padding: 10
    // Las acciones destructivas piden una segunda pulsación para confirmar.
    property string armed: ""
    readonly property var actions: [
        { id: "suspend", key: "s", label: "Suspender", short: "Pausa el equipo", glyph: "", confirm: false, command: ["systemctl", "suspend"] },
        { id: "logout", key: "c", label: "Cerrar sesión", short: "Cierra Hyprland", glyph: "", confirm: true, command: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
        { id: "reboot", key: "r", label: "Reiniciar", short: "Vuelve a encender", glyph: "", confirm: true, command: ["systemctl", "reboot"] },
        { id: "poweroff", key: "a", label: "Apagar", short: "Apaga el equipo", glyph: "", confirm: true, command: ["systemctl", "poweroff"] }
    ]

    implicitWidth: 580
    implicitHeight: frame.height + padding * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"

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

    ClippingRectangle {
        id: frame

        x: root.padding
        y: root.padding
        width: parent.width - root.padding * 2
        height: column.height + 2
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            id: column

            x: 1
            y: 1
            width: parent.width - 2

            Row {
                Repeater {
                    model: root.actions

                    Row {
                        id: cell

                        required property var modelData
                        required property int index
                        readonly property bool isArmed: root.armed === modelData.id

                        Item {
                            width: (column.width - (root.actions.length - 1)) / root.actions.length
                            height: 124

                            // El relleno se extiende bajo el borde del marco: el recorte deja 1 px sin cubrir.
                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: cell.index === 0 ? -1 : 0
                                anchors.rightMargin: cell.index === root.actions.length - 1 ? -1 : 0
                                color: cell.isArmed ? Qt.rgba(0.97, 0.46, 0.56, 0.15) : Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.05 : 0)

                                Behavior on color { ColorAnimation { duration: 110 } }
                            }

                            Text {
                                x: 8
                                y: parent.height - height - 5
                                text: cell.modelData.key.toUpperCase()
                                color: Qt.rgba(1, 1, 1, 0.35)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 12

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: cell.modelData.glyph
                                    color: cell.isArmed ? "#f7768e" : "#ffffff"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 32
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: cell.isArmed ? "Pulsa otra vez" : cell.modelData.label
                                    color: cell.isArmed ? "#f7768e" : Qt.rgba(1, 1, 1, 0.85)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                }
                            }

                            HoverHandler {
                                id: hover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                id: tap
                                onTapped: root.run(cell.modelData)
                            }
                        }

                        Rectangle {
                            visible: cell.index < root.actions.length - 1
                            width: 1
                            height: 124
                            color: Qt.rgba(1, 1, 1, 0.07)
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.07)
            }

            Item {
                width: parent.width
                height: 36

                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.armed !== "" ? "Pulsa otra vez para confirmar" : "S  C  R  A  atajos"
                    color: root.armed !== "" ? "#f7768e" : Qt.rgba(1, 1, 1, 0.45)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                Text {
                    x: parent.width - width - 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Esc  Cancelar"
                    color: Qt.rgba(1, 1, 1, 0.4)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }
            }
        }
    }
}
