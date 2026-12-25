import QtQuick
import qs.components
import qs.services

// Aviso tras aplicar un cambio de pantalla: si no se confirma, se revierte solo.
PanelFrame {
    id: root

    Item {
        width: parent.width
        height: 64

        MonoText {
            x: 18
            y: 14
            text: "¿conservar los cambios?"
            font.pixelSize: 15
            font.bold: true
        }

        MonoText {
            x: 18
            y: 40
            text: "se revierten solos en " + Monitors.remaining + " s"
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 11
        }
    }

    Sep {}

    Item {
        width: parent.width
        height: 44

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "revertir"
            color: Qt.rgba(1, 1, 1, 0.45)
            opacity: revertHover.hovered ? 1 : 0.85

            HoverHandler {
                id: revertHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler { onTapped: Monitors.revert() }
        }

        MonoText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "conservar"
            color: "#7aa2f7"
            opacity: keepHover.hovered ? 0.7 : 1

            HoverHandler {
                id: keepHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler { onTapped: Monitors.keep() }
        }
    }
}
