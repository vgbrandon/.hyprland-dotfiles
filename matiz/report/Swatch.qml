import QtQuick

// Muestra de color con su nombre y su valor debajo.
Column {
    id: root

    property color tone: "transparent"
    property string name: ""
    property string note: tone.toString()
    property int size: 56

    width: size
    spacing: 6

    Rectangle {
        width: parent.width
        height: Math.min(root.size, 56)
        radius: 8
        color: root.tone
        border.width: 1
        border.color: Qt.alpha(Report.text, 0.12)
    }
    Label {
        width: parent.width
        text: root.name
        font.pixelSize: 12
        lineHeight: 1
        visible: text !== ""
    }
    Label {
        width: parent.width
        text: root.note
        color: Report.dim
        font.pixelSize: 11
        lineHeight: 1.1
        visible: text !== ""
    }
}
