import QtQuick
import qs.components
import qs.services

// Panel de la pantalla de bloqueo, pegado al borde inferior o superior y fusionado con el marco.
Rectangle {
    id: root

    // Borde al que está pegado: bottom o top.
    property string side: "bottom"
    // Pegado también al marco izquierdo (flushStart) o derecho (flushEnd).
    property bool flushStart: false
    property bool flushEnd: false
    default property alias content: body.data
    property real contentWidth: 0
    property real contentHeight: 0

    readonly property bool atTop: side === "top"
    readonly property real fillet: 10
    readonly property real pad: 8
    readonly property real ring: Settings.frame
    // El aro cuenta como parte del relleno para que el borde no se vea más grueso.
    readonly property real sidePad: Math.max(0, pad - ring)
    readonly property real startExtra: flushStart ? ring : 0
    readonly property real endExtra: flushEnd ? ring : 0
    readonly property real startPad: flushStart ? sidePad : pad
    readonly property real endPad: flushEnd ? sidePad : pad

    implicitWidth: contentWidth + startPad + startExtra + endPad + endExtra
    implicitHeight: pad + contentHeight + sidePad + ring
    topLeftRadius: atTop || flushStart ? 0 : fillet
    topRightRadius: atTop || flushEnd ? 0 : fillet
    bottomLeftRadius: atTop && !flushStart ? fillet : 0
    bottomRightRadius: atTop && !flushEnd ? fillet : 0
    color: "#1a1b26"

    EdgeFillets {
        side: root.side
        ring: root.ring
        radius: root.fillet
        flushStart: root.flushStart
        flushEnd: root.flushEnd
        sideRing: root.ring
    }

    Item {
        id: body

        x: root.startPad + root.startExtra
        y: root.atTop ? root.ring + root.sidePad : root.pad
        width: root.contentWidth
        height: root.contentHeight
    }
}
