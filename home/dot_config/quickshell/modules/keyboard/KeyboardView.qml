import QtQuick
import qs.services

Rectangle {
    id: root

    required property string layoutId

    signal closeRequested

    readonly property int margin: 10
    readonly property var layout: Keyboard.layouts.find(l => l.id === layoutId) ?? Keyboard.layouts[0]

    implicitWidth: map.implicitWidth + 32 + 2 + margin * 2
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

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
                    text: root.layout.label
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                    font.bold: true
                }

                Text {
                    x: 16
                    y: 32
                    text: root.layout.short
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.letterSpacing: 1
                }

                // Solo las distribuciones distintas de US tienen teclas que cambian.
                Row {
                    visible: root.layoutId !== "us"
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 12
                        height: 12
                        radius: 3
                        color: Qt.rgba(0.48, 0.64, 0.97, 0.2)
                        border.width: 1
                        border.color: Qt.rgba(0.48, 0.64, 0.97, 0.55)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Cambia respecto a US"
                        color: Qt.rgba(1, 1, 1, 0.45)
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

            Item {
                width: parent.width
                height: map.implicitHeight + 32

                KeyboardMap {
                    id: map

                    x: 16
                    y: 16
                    layoutId: root.layoutId
                }
            }
        }
    }
}
