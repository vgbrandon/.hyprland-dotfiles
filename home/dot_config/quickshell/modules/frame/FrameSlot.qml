import QtQuick
import qs.components

// Hueco de un panel del marco: recorta el contenido a lo que ya ha salido del borde.
// Va dentro de un Item que ocupa toda la pantalla; la forma la dibuja geometry.js a partir de shape.
Item {
    id: root

    property string side: "bottom"
    property bool open: false
    // Grosor del marco en ese lado, y cuánto de él cuenta como parte del contenido.
    property real edge: 0
    property real overlap: 0
    property alias content: loader.sourceComponent

    readonly property bool horizontal: side === "top" || side === "bottom"
    readonly property real progress: Math.max(0, spring.value)
    readonly property real depth: Math.max(0, (horizontal ? loader.height : loader.width) - overlap)
    readonly property real out: progress * depth
    readonly property var shape: ({
        side: side,
        center: horizontal ? parent.width / 2 : parent.height / 2,
        length: horizontal ? loader.width : loader.height,
        depth: depth,
        p: progress
    })

    width: horizontal ? loader.width : out
    height: horizontal ? out : loader.height
    x: side === "left" ? edge : side === "right" ? parent.width - edge - width : (parent.width - width) / 2
    y: side === "top" ? edge : side === "bottom" ? parent.height - edge - height : (parent.height - height) / 2
    clip: true
    visible: out > 0.5

    Spring {
        id: spring

        target: root.open ? 1 : 0
        stiffness: root.open ? 210 : 230
        damping: root.open ? 21 : 30
    }

    // Pegado al filo que avanza, y visible solo cuando ya hay sitio.
    Loader {
        id: loader

        x: root.side === "left" ? root.width - width : 0
        y: root.side === "top" ? root.height - height : 0
        opacity: Math.min(1, Math.max(0, (root.progress - 0.3) / 0.45))
    }
}
