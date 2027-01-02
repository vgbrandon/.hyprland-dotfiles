import QtQuick
import qs.services

// Cabecera de 44 px: título a la izquierda; a la derecha un texto o un interruptor off / on.
Item {
    id: root

    property string title
    property string side
    property bool switchable: false
    property bool checked: false
    property string offText: "off"
    property string onText: "on"
    default property alias extra: right.data

    signal toggled

    width: parent ? parent.width : 0
    height: 44

    MonoText {
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        font.pixelSize: 15
        font.bold: true
    }

    Row {
        id: right

        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        MonoText { visible: !root.switchable && root.side !== ""; text: root.side; color: Theme.fg(0.45) }

        TextSwitch {
            visible: root.switchable
            checked: root.checked
            offText: root.offText
            onText: root.onText
            onToggled: root.toggled()
        }
    }
}
