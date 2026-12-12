import QtQuick
import Quickshell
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

    implicitWidth: row.width + padding * 2
    implicitHeight: row.height + padding * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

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
        id: row

        x: root.padding
        y: root.padding
        spacing: 8

        Repeater {
            model: root.actions

            Rectangle {
                id: tile

                required property var modelData
                required property int index
                readonly property bool isArmed: root.armed === modelData.id

                width: 148
                height: 140
                radius: Math.max(0, HyprGaps.rounding - 2)
                color: isArmed ? Qt.rgba(0.97, 0.46, 0.56, 0.14) : Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.06 : 0)
                border.width: 1
                border.color: isArmed ? Qt.rgba(0.97, 0.46, 0.56, 0.6) : Qt.rgba(1, 1, 1, hover.hovered ? 0.12 : 0.06)

                Behavior on color { ColorAnimation { duration: 110 } }
                Behavior on border.color { ColorAnimation { duration: 110 } }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    y: 10
                    text: tile.modelData.key.toUpperCase()
                    color: Qt.rgba(1, 1, 1, 0.25)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 14

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.modelData.glyph
                        color: tile.isArmed ? "#f7768e" : "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 30
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.isArmed ? "Pulsa otra vez" : tile.modelData.label
                        color: tile.isArmed ? "#f7768e" : Qt.rgba(1, 1, 1, 0.85)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    id: tap
                    onTapped: root.run(tile.modelData)
                }
            }
        }
    }
}
