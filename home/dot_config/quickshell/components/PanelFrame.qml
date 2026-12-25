import QtQuick

// Marco común de los paneles: borde de 1 px en el propio borde y contenido en columna.
Rectangle {
    id: root

    default property alias content: body.data
    property int panelWidth: 340

    implicitWidth: panelWidth
    implicitHeight: body.height + 2
    radius: 8
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.14)

    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Column {
        id: body

        x: 1
        y: 1
        width: parent.width - 2
    }
}
