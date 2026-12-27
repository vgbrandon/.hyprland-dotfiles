import QtQuick
import qs.components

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
            color: root.current === modelData.value ? "#7aa2f7" : hover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)

            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler { onTapped: root.picked(parent.modelData.value) }
        }
    }
}
