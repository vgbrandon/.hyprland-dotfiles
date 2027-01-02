import QtQuick
import qs.components
import qs.services

// Selector de texto: una opción resaltada entre varias, para las filas de ajustes.
Row {
    id: root

    property var options: []
    property string current
    signal picked(string value)

    spacing: 14

    Repeater {
        model: root.options

        MonoText {
            required property var modelData

            text: modelData.name
            font.pixelSize: 12
            color: root.current === modelData.value ? Theme.accent : hover.hovered ? Theme.text : Theme.fg(0.45)

            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler { onTapped: root.picked(parent.modelData.value) }
        }
    }
}
