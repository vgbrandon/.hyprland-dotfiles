import QtQuick
import Quickshell.Widgets
import qs.services

// Aviso tras aplicar un cambio de pantalla: si no se confirma, se revierte solo.
Rectangle {
    id: root

    readonly property int margin: 10

    implicitWidth: 360
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"

    ClippingRectangle {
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
                height: 60

                Column {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "¿Conservar los cambios?"
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Text {
                        text: "Se revierten solos en " + Monitors.remaining + " s"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.07)
            }

            Row {
                Repeater {
                    model: [{ label: "Revertir" }, { label: "Conservar" }]

                    Row {
                        id: choice

                        required property var modelData
                        required property int index
                        readonly property bool keep: index === 1

                        Item {
                            width: (column.width - 1) / 2
                            height: 42

                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: choice.index === 0 ? -1 : 0
                                anchors.rightMargin: choice.index === 1 ? -1 : 0
                                anchors.bottomMargin: -1
                                color: tap.pressed ? Qt.rgba(1, 1, 1, 0.1) : hover.hovered ? (choice.keep ? Qt.rgba(0.48, 0.64, 0.97, 0.22) : Qt.rgba(1, 1, 1, 0.05)) : (choice.keep ? Qt.rgba(0.48, 0.64, 0.97, 0.15) : "transparent")
                            }

                            Text {
                                anchors.centerIn: parent
                                text: choice.modelData.label
                                color: choice.keep ? "#7aa2f7" : "#ffffff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }

                            HoverHandler {
                                id: hover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                id: tap
                                onTapped: choice.keep ? Monitors.keep() : Monitors.revert()
                            }
                        }

                        Rectangle {
                            visible: choice.index === 0
                            width: 1
                            height: 42
                            color: Qt.rgba(1, 1, 1, 0.07)
                        }
                    }
                }
            }
        }
    }
}
