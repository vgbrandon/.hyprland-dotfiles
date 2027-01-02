import QtQuick
import qs.services

// Fila de ajustes: nombre (y una pista opcional) a la izquierda, el control a la derecha.
Item {
    id: root

    property string label
    property string hint
    property string glyph
    default property alias control: right.data

    // Si el control no cabe junto al texto, baja a su propia línea.
    readonly property real textX: glyph !== "" ? 56 : 24
    readonly property bool stacked: text.implicitWidth + right.implicitWidth + textX + 48 > width

    width: parent ? parent.width : 0
    height: stacked ? 8 + text.implicitHeight + 8 + right.implicitHeight + 12 : hint !== "" ? 52 : 40

    MonoText {
        visible: root.glyph !== ""
        x: 24
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        text: root.glyph
        color: Theme.fg(0.55)
        font.pixelSize: 15
    }

    Column {
        id: text

        x: root.textX
        y: root.stacked ? 8 : Math.round((root.height - height) / 2)
        spacing: 2

        MonoText { text: root.label }

        MonoText {
            visible: root.hint !== ""
            text: root.hint
            color: Theme.fg(0.45)
            font.pixelSize: 10
        }
    }

    Row {
        id: right

        x: root.stacked ? root.textX : root.width - 24 - implicitWidth
        y: root.stacked ? 8 + text.implicitHeight + 8 : Math.round((root.height - height) / 2)
        spacing: 10
    }
}
