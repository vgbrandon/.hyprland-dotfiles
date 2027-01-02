import QtQuick

// Un paso del informe: la explicación a la izquierda y la prueba a la derecha.
Item {
    id: root

    property int step: 0
    property string title: ""
    property string theory: ""
    property string body: ""
    default property alias content: slot.data
    // En media pantalla no caben las dos columnas.
    readonly property bool wide: width >= 1000

    width: parent.width
    height: (wide ? Math.max(words.height, slot.height) : words.height + 28 + slot.height) + 72

    Rectangle {
        width: parent.width
        height: 1
        color: Qt.alpha(Report.border, 0.7)
    }

    Column {
        id: words

        y: 36
        width: root.wide ? 290 : parent.width
        spacing: 10

        Label {
            text: root.step
            color: Report.dim
        }
        Label {
            width: parent.width
            text: root.title
            font.pixelSize: 20
            font.bold: true
            lineHeight: 1.1
        }
        Label {
            width: parent.width
            text: root.theory
            color: Report.accent
            visible: text !== ""
        }
        Label {
            width: parent.width
            text: root.body
            color: Report.dim
        }
    }

    Item {
        id: slot

        x: root.wide ? 340 : 0
        y: root.wide ? 36 : words.y + words.height + 28
        width: parent.width - x
        height: childrenRect.height
    }
}
