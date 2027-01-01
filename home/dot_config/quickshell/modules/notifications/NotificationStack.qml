import QtQuick

// Pila de notificaciones; el fondo es el propio marco.
Item {
    id: root

    required property var model
    property bool fromTop: true
    readonly property real pad: 8
    // Grosor del aro (cero a pantalla completa) y si la barra ocupa el borde del que sale o el costado al que se pega.
    property real ring: 0
    property bool onBar: false
    property bool sideOnBar: false
    property bool flushStart: false
    property bool flushEnd: false
    // Donde toca la barra no hay relleno y donde toca el marco el aro cuenta como parte de él: así el borde no se ve más grueso.
    readonly property real flushPad: sideOnBar ? 0 : Math.max(0, pad - ring)
    readonly property real startPad: flushStart ? flushPad : pad
    readonly property real endPad: flushEnd ? flushPad : pad
    readonly property real nearPad: onBar ? 0 : pad
    // Se conserva al vaciarse para que el panel no se encoja mientras se repliega.
    property real listHeight: 0

    implicitWidth: 380 + startPad + endPad
    implicitHeight: listHeight + pad + nearPad

    Behavior on listHeight {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    ListView {
        id: list

        x: root.startPad
        y: root.fromTop ? root.nearPad : root.pad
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
