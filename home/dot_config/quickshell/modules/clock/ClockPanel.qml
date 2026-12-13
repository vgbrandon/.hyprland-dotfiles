import QtQuick
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    property date now: new Date()

    readonly property int margin: 10
    readonly property var cells: [
        { value: Qt.formatTime(now, "HH"), label: "horas" },
        { value: Qt.formatTime(now, "mm"), label: "min" },
        { value: Qt.formatTime(now, "ss"), label: "seg" }
    ]

    function refresh() {
        now = new Date();
    }

    implicitWidth: 352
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

            Row {
                Repeater {
                    model: root.cells

                    Row {
                        id: cell

                        required property var modelData
                        required property int index

                        Item {
                            width: (column.width - 2) / 3
                            height: 84

                            // Los segundos van resaltados; el relleno se extiende bajo el borde, que el recorte deja 1 px sin cubrir.
                            Rectangle {
                                visible: cell.index === 2
                                anchors.fill: parent
                                anchors.rightMargin: -1
                                anchors.topMargin: -1
                                color: Qt.rgba(0.48, 0.64, 0.97, 0.15)
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 2

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: cell.modelData.value
                                    color: "#ffffff"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 32
                                    font.bold: true
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: cell.modelData.label
                                    color: Qt.rgba(1, 1, 1, 0.45)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }
                            }
                        }

                        Rectangle {
                            visible: cell.index < 2
                            width: 1
                            height: 84
                            color: Qt.rgba(1, 1, 1, 0.07)
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.07)
            }

            Item {
                width: parent.width
                height: 34

                Text {
                    anchors.centerIn: parent
                    text: root.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM yyyy")
                    color: Qt.rgba(1, 1, 1, 0.7)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }
        }
    }
}
