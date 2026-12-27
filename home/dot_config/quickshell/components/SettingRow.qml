import QtQuick

// Fila de ajustes: nombre (y una pista opcional) a la izquierda, el control a la derecha.
Item {
    id: root

    property string label
    property string hint
    property string glyph
    default property alias control: right.data

    width: parent ? parent.width : 0
    height: hint !== "" ? 52 : 40

    MonoText {
        visible: root.glyph !== ""
        x: 24
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        text: root.glyph
        color: Qt.rgba(1, 1, 1, 0.55)
        font.pixelSize: 15
    }

    Column {
        x: root.glyph !== "" ? 56 : 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        MonoText { text: root.label }

        MonoText {
            visible: root.hint !== ""
            text: root.hint
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }
    }

    Row {
        id: right

        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
    }
}
