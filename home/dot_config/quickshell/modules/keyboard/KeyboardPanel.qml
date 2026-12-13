import QtQuick
import qs.services

Rectangle {
    id: root

    readonly property int margin: 10

    // Pide ver el teclado de una distribución en grande.
    signal viewRequested(string layoutId)

    implicitWidth: 352
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

    // Las líneas separadoras llegan de lado a lado del marco.
    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    Rectangle {
        id: frame

        x: root.margin
        y: root.margin
        width: parent.width - root.margin * 2
        height: column.height + 2
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            id: column

            x: 1
            y: 1
            width: parent.width - 2

            Item {
                width: parent.width
                height: 54

                Text {
                    x: 16
                    y: 9
                    text: "Teclado"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                    font.bold: true
                }

                Text {
                    x: 16
                    y: 32
                    text: Keyboard.current.label
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                // Ver el teclado de la distribución en uso.
                Item {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 26

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: Qt.rgba(1, 1, 1, viewTap.pressed ? 0.1 : viewHover.hovered ? 0.06 : 0)

                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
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

            Separator {}

            Text {
                leftPadding: 16
                topPadding: 10
                bottomPadding: 6
                text: "DISTRIBUCIONES"
                color: Qt.rgba(1, 1, 1, 0.4)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
                font.letterSpacing: 1.5
            }

            Repeater {
                model: Keyboard.layouts

                Rectangle {
                    id: item

                    required property var modelData
                    required property int index
                    // La distribución en uso lleva el punto relleno.
                    readonly property bool current: Keyboard.index === index

                    width: column.width
                    height: 34
                    color: Qt.rgba(1, 1, 1, rowTap.pressed ? 0.1 : rowHover.hovered ? 0.05 : 0)

                    Behavior on color { ColorAnimation { duration: 100 } }

                    Rectangle {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: item.current ? "#7aa2f7" : "transparent"
                        border.width: 1
                        border.color: item.current ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.3)
                    }

                    Text {
                        x: 34
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.label
                        color: item.current ? "#ffffff" : Qt.rgba(1, 1, 1, 0.65)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.short
                        color: Qt.rgba(1, 1, 1, 0.4)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.letterSpacing: 1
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
    }
}
