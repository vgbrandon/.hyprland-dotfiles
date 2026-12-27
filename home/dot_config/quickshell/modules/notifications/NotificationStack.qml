import QtQuick
import qs.components
import qs.services

// Pila de notificaciones pegada al borde superior o inferior, fusionada con el marco (o con la barra).
Rectangle {
    id: root

    required property var model
    property string from: "top"
    property bool onBar: false
    readonly property bool fromTop: from === "top"
    readonly property real fillet: 10
    readonly property real pad: 8
    readonly property real ring: onBar ? 0 : Settings.frame
    // Pegada a un costado, llega hasta su marco (o su barra) y se funde con él; sideRing es lo que mide ese aro.
    property bool flushStart: false
    property bool flushEnd: false
    property real sideRing: 0
    readonly property real startExtra: flushStart ? sideRing : 0
    readonly property real endExtra: flushEnd ? sideRing : 0
    // Donde toca la barra no hay relleno y donde toca el marco el aro cuenta como parte de él: así el borde no se ve más grueso.
    readonly property real startPad: flushStart ? (sideRing === 0 ? 0 : Math.max(0, pad - sideRing)) : pad
    readonly property real endPad: flushEnd ? (sideRing === 0 ? 0 : Math.max(0, pad - sideRing)) : pad
    readonly property real nearPad: onBar ? 0 : Math.max(0, pad - ring)
    // Se conserva al vaciarse para que el panel no se encoja mientras se repliega.
    property real listHeight: 0

    implicitWidth: 380 + startPad + endPad + startExtra + endExtra
    implicitHeight: listHeight + pad + ring + nearPad
    topLeftRadius: fromTop || flushStart ? 0 : fillet
    topRightRadius: fromTop || flushEnd ? 0 : fillet
    bottomLeftRadius: fromTop && !flushStart ? fillet : 0
    bottomRightRadius: fromTop && !flushEnd ? fillet : 0
    color: "#1a1b26"

    Behavior on listHeight {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    EdgeFillets {
        side: root.fromTop ? "top" : "bottom"
        ring: root.ring
        radius: root.fillet
        flushStart: root.flushStart
        flushEnd: root.flushEnd
        sideRing: root.sideRing
    }

    ListView {
        id: list

        x: root.startPad + root.startExtra
        y: root.fromTop ? root.ring + root.nearPad : root.pad
        width: 380
        height: root.listHeight
        interactive: false
        spacing: 8
        model: root.model
        verticalLayoutDirection: root.fromTop ? ListView.TopToBottom : ListView.BottomToTop
        onContentHeightChanged: if (count > 0) root.listHeight = contentHeight

        delegate: NotificationCard {
            required property var modelData

            width: list.width
            notification: modelData
        }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 160 }
        }
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: 180; easing.type: Easing.OutCubic }
        }
    }
}
