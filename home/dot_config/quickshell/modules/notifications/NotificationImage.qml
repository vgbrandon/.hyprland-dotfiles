import QtQuick
import Quickshell.Widgets
import qs.services

// Imagen cuadrada de la notificación; si no hay o no carga, un icono genérico.
ClippingRectangle {
    id: root

    // «color:#RRGGBB» pinta una muestra de color en lugar de una imagen (la usa el selector de color).
    property string source: ""
    readonly property bool isColor: source.startsWith("color:")

    width: 48
    height: 48
    radius: 8
    color: isColor ? source.substring(6) : Theme.fg(0.06)
    border.width: isColor ? 1 : 0
    border.color: Theme.fg(0.2)

    Image {
        id: image

        anchors.fill: parent
        source: root.isColor ? "" : root.source
        sourceSize: Qt.size(128, 128)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
    }

    Text {
        anchors.centerIn: parent
        visible: !root.isColor && image.status !== Image.Ready
        text: ""
        color: Theme.fg(0.5)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: root.width * 0.42
    }
}
