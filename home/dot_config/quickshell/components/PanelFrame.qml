import QtQuick
import qs.services

// Marco común de los paneles: contenido en columna. Dentro de un popup de la barra se funde con ella;
// en cualquier otro sitio lleva borde de 1 px.
Rectangle {
    id: root

    default property alias content: body.data
    property int panelWidth: 340

    readonly property bool fused: parent?.fusedHost === true
    // El popup siempre cuelga de la barra, así que el lado pegado es el de la barra.
    readonly property string from: Settings.shownSide
    readonly property real fillet: 10
    readonly property real inset: fused ? 0 : 1
    // Pegado a un marco lateral (inicio = izquierda o arriba): llega hasta él y se funde con su aro.
    readonly property bool flushStart: fused && parent.flushStart === true
    readonly property bool flushEnd: fused && parent.flushEnd === true
    readonly property real ring: Settings.frame
    readonly property bool alongX: from === "top" || from === "bottom"
    readonly property real startExtra: flushStart ? ring : 0
    readonly property real endExtra: flushEnd ? ring : 0

    implicitWidth: panelWidth
    implicitHeight: body.height + inset * 2
    radius: 8
    // Las esquinas del lado de la barra no se redondean; las del lado de un marco al que se pega, tampoco.
    topLeftRadius: fused ? (from === "top" || from === "left" || (from === "right" && flushStart) || (from === "bottom" && flushStart) ? 0 : fillet) : radius
    topRightRadius: fused ? (from === "top" || from === "right" || (from === "left" && flushStart) || (from === "bottom" && flushEnd) ? 0 : fillet) : radius
    bottomLeftRadius: fused ? (from === "bottom" || from === "left" || (from === "right" && flushEnd) || (from === "top" && flushStart) ? 0 : fillet) : radius
    bottomRightRadius: fused ? (from === "bottom" || from === "right" || (from === "left" && flushEnd) || (from === "top" && flushEnd) ? 0 : fillet) : radius
    color: "#1a1b26"
    border.width: fused ? 0 : 1
    border.color: Qt.rgba(1, 1, 1, 0.14)

    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    // Lo que ocupa el aro del marco al que se pega, para que el panel y la barra no dejen hueco.
    Rectangle {
        visible: root.flushStart
        color: root.color
        x: root.alongX ? -root.ring : 0
        y: root.alongX ? 0 : -root.ring
        width: root.alongX ? root.ring : root.width
        height: root.alongX ? root.height : root.ring
    }

    Rectangle {
        visible: root.flushEnd
        color: root.color
        x: root.alongX ? root.width : 0
        y: root.alongX ? 0 : root.height
        width: root.alongX ? root.ring : root.width
        height: root.alongX ? root.height : root.ring
    }

    EdgeFillets {
        visible: root.fused
        side: root.from
        ring: 0
        away: root.parent?.away ?? 0
        radius: root.fillet
        flushStart: root.flushStart
        flushEnd: root.flushEnd
        sideRing: root.ring
        x: root.alongX ? -root.startExtra : 0
        y: root.alongX ? 0 : -root.startExtra
        width: root.width + (root.alongX ? root.startExtra + root.endExtra : 0)
        height: root.height + (root.alongX ? 0 : root.startExtra + root.endExtra)
    }

    Column {
        id: body

        x: root.inset
        y: root.inset
        width: parent.width - root.inset * 2
    }
}
