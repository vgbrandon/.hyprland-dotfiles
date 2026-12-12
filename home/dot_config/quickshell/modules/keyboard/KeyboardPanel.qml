import QtQuick
import qs.services

Rectangle {
    id: root

    readonly property int padding: 10

    // Al pulsar una distribución se pide ver su teclado.
    signal viewRequested(string layoutId)

    implicitWidth: 340
    implicitHeight: column.y + column.height + padding
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    Text {
        id: header

        x: root.padding + 8
        y: root.padding + 6
        text: "DISTRIBUCIONES"
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 1.5
    }

    Column {
        id: column

        x: root.padding
        y: header.y + header.height + 8
        width: parent.width - root.padding * 2
        spacing: 2

        Repeater {
            model: Keyboard.layouts

            Rectangle {
                id: item

                required property var modelData
                required property int index
                readonly property bool current: Keyboard.index === index

                width: column.width
                height: 48
                radius: Math.max(0, HyprGaps.rounding - root.padding + 2)
                // La distribución en uso queda sombreada y con borde.
                color: current ? Qt.rgba(0.48, 0.64, 0.97, 0.16) : Qt.rgba(1, 1, 1, rowTap.pressed ? 0.1 : rowHover.hovered ? 0.06 : 0)
                border.width: current ? 1 : 0
                border.color: Qt.rgba(0.48, 0.64, 0.97, 0.6)
                scale: rowTap.pressed ? 0.98 : 1

                Behavior on color { ColorAnimation { duration: 100 } }
                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutBack } }

                Rectangle {
                    id: badge

                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: HyprGaps.rounding
                    color: Qt.rgba(1, 1, 1, badgeHover.hovered ? 0.18 : item.current ? 0.1 : 0.06)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, badgeHover.hovered ? 0.2 : 0.06)

                    // El icono abre el teclado en grande; el resto de la fila activa la distribución.
                    HoverHandler {
                        id: badgeHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                    }
                }

                Column {
                    anchors.left: badge.right
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: item.modelData.label
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }
                }

                HoverHandler {
                    id: rowHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    id: rowTap
                    onTapped: point => {
                        if (badge.contains(item.mapToItem(badge, point.position)))
                            root.viewRequested(item.modelData.id);
                        else
                            Keyboard.select(item.index);
                    }
                }
            }
        }
    }
}
