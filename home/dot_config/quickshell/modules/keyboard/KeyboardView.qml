import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    required property string layoutId

    signal closeRequested

    readonly property var layout: Keyboard.layouts.find(l => l.id === layoutId) ?? Keyboard.layouts[0]

    panelWidth: map.implicitWidth + 32 + 2

    PanelHead {
        title: root.layout.label.toLowerCase()
        side: root.layout.short.toLowerCase()

        // Solo las distribuciones distintas de US tienen teclas que cambian.
        Row {
            visible: root.layoutId !== "us"
            spacing: 8

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                radius: 3
                color: Qt.rgba(0.48, 0.64, 0.97, 0.1)
                border.width: 1
                border.color: "#7aa2f7"
            }

            MonoText {
                anchors.verticalCenter: parent.verticalCenter
                text: "cambia respecto a us"
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
            }
        }
    }

    Sep {}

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
