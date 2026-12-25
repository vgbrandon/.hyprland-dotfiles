import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    // Pide ver el teclado de una distribución en grande.
    signal viewRequested(string layoutId)

    PanelHead {
        title: "teclado"

        // Ver el teclado de la distribución en uso; la caja solo aparece con el cursor encima.
        Rectangle {
            width: 32
            height: 28
            radius: 6
            color: Qt.rgba(1, 1, 1, viewTap.pressed ? 0.1 : viewHover.hovered ? 0.06 : 0)

            MonoText {
                anchors.centerIn: parent
                text: "\uf11c"
                font.pixelSize: 14
            }

            HoverHandler {
                id: viewHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                id: viewTap
                onTapped: root.viewRequested(Keyboard.current.id)
            }
        }
    }

    Sep {}

    MonoText {
        leftPadding: 18
        topPadding: 12
        bottomPadding: 6
        text: "distribuciones"
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 10
    }

    Repeater {
        model: Keyboard.layouts

        Item {
            id: item

            required property var modelData
            required property int index
            // La distribución en uso lleva la barra vertical.
            readonly property bool current: Keyboard.index === index

            width: root.width - 2
            height: 36

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(1, 1, 1, rowTap.pressed ? 0.08 : rowHover.hovered ? 0.04 : 0)
            }

            SelectBar { visible: item.current }

            MonoText {
                x: 24
                anchors.verticalCenter: parent.verticalCenter
                text: item.modelData.label
                color: item.current ? "#7aa2f7" : "#ffffff"
            }

            MonoText {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: item.modelData.short
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 10
            }

            HoverHandler {
                id: rowHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                id: rowTap
                onTapped: Keyboard.select(item.index)
            }
        }
    }

    Item { width: 1; height: 6 }
}
