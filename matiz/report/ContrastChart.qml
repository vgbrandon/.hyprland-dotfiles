import QtQuick

// Contraste APCA de cada papel sobre el fondo y el que se buscaba.
Column {
    id: root

    spacing: 14

    Repeater {
        model: Report.data ? Report.data.contrast : []

        Item {
            id: row

            required property var modelData
            readonly property real track: width - 260

            width: root.width
            height: 24

            Label {
                anchors.verticalCenter: parent.verticalCenter
                width: 200
                text: Report.names[row.modelData.role]
                color: row.modelData.color
                lineHeight: 1
            }
            Rectangle {
                x: 200
                anchors.verticalCenter: parent.verticalCenter
                width: row.track * row.modelData.value / 108
                height: 12
                topRightRadius: 4
                bottomRightRadius: 4
                color: row.modelData.color
            }
            Rectangle {
                x: 200 + row.track * row.modelData.target / 108
                width: 2
                height: parent.height
                color: Report.text
            }
            Label {
                x: 200 + row.track * row.modelData.value / 108 + 12
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(row.modelData.value)
                lineHeight: 1
            }
        }
    }

    Label {
        x: 200
        text: "La raya vertical es el mínimo buscado. Escala de 0 a 108."
        color: Report.dim
        font.pixelSize: 11
    }
}
