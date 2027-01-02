import QtQuick
import qs.services

// Marco común de los paneles: contenido en columna. Dentro del marco (ver FrameSlot) no lleva fondo propio;
// en cualquier otro sitio lleva borde de 1 px.
Rectangle {
    id: root

    default property alias content: body.data
    property int panelWidth: 340

    readonly property bool fused: parent?.fusedHost === true
    readonly property real inset: fused ? 0 : 1

    implicitWidth: panelWidth
    implicitHeight: body.height + inset * 2
    radius: 8
    color: fused ? "transparent" : Theme.background
    border.width: fused ? 0 : 1
    border.color: Theme.fg(0.14)

    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Column {
        id: body

        x: root.inset
        y: root.inset
        width: parent.width - root.inset * 2
    }
}
