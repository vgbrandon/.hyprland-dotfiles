import QtQuick
import Quickshell
import qs.components
import qs.services

// Botones de energía de la pantalla de bloqueo; reiniciar y apagar piden una segunda pulsación.
Row {
    id: root

    property string armed: ""
    readonly property var actions: [
        { id: "suspend", glyph: "\uf186", confirm: false, command: ["systemctl", "suspend"] },
        { id: "reboot", glyph: "\uf021", confirm: true, command: ["systemctl", "reboot"] },
        { id: "poweroff", glyph: "\uf011", confirm: true, command: ["systemctl", "poweroff"] }
    ]

    spacing: 4

    Timer {
        id: disarm

        interval: 3000
        onTriggered: root.armed = ""
    }

    Repeater {
        model: root.actions

        delegate: Item {
            id: button

            required property var modelData

            width: 40
            height: 40

            MonoText {
                anchors.centerIn: parent
                text: button.modelData.glyph
                font.pixelSize: 17
                color: root.armed === button.modelData.id ? Theme.red : hover.hovered ? Theme.accent : Theme.fg(0.6)
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: {
                    if (button.modelData.confirm && root.armed !== button.modelData.id) {
                        root.armed = button.modelData.id;
                        disarm.restart();
                        return;
                    }
                    root.armed = "";
                    Quickshell.execDetached(button.modelData.command);
                }
            }
        }
    }
}
