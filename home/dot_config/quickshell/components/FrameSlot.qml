import QtQuick
import QtQuick.Shapes
import "geometry.js" as Geometry
import qs.services

// Panel que sale del marco: dibuja su forma fundida con el aro y recorta el contenido a lo que ya ha salido.
// Ocupa toda la pantalla; el contenido mide contentWidth × contentHeight (de pared a pared si toca ambos costados).
FocusScope {
    id: root

    required property var info
    property string side: "bottom"
    property bool open: false
    // Se adueña del teclado y un clic fuera lo cierra.
    property bool modal: true
    property bool clickable: modal
    property real contentWidth: 0
    property real contentHeight: 0
    default property alias content: holder.data

    // Parte del contenido que queda bajo el aro: así su margen no se suma al grosor del marco.
    property real overlap: onBar ? 0 : info.edge
    // Pegado a la pared del principio (izquierda o arriba) o del final.
    property bool flushStart: false
    property bool flushEnd: false
    property real center: (horizontal ? width : height) / 2

    signal dismissed

    readonly property bool horizontal: side === "top" || side === "bottom"
    readonly property bool onBar: info.side === side
    readonly property real line: info.inset(side)
    readonly property real startWall: info.inset(horizontal ? "left" : "top")
    readonly property real endWall: (horizontal ? width : height) - info.inset(horizontal ? "right" : "bottom")
    readonly property real length: flushStart && flushEnd ? endWall - startWall : horizontal ? contentWidth : contentHeight
    readonly property real start: flushStart ? startWall : flushEnd ? endWall - length : Math.round(center - length / 2)
    readonly property real depth: Math.max(0, (horizontal ? contentHeight : contentWidth) - overlap)
    property real progress: Math.max(0, spring.value)
    readonly property real out: progress * depth
    readonly property Item region: box

    anchors.fill: parent

    onOpenChanged: {
        if (open && modal)
            forceActiveFocus();
    }

    Keys.onEscapePressed: event => {
        event.accepted = modal;
        if (modal)
            dismissed();
    }

    property var host: null

    function enlist() {
        if (host)
            host.remove(root);
        host = info;
        host.add(root);
    }

    onInfoChanged: enlist()
    Component.onCompleted: {
        if (!host)
            enlist();
    }
    Component.onDestruction: {
        if (host)
            host.remove(root);
    }

    Spring {
        id: spring

        // El rebote es proporcional al recorrido: en un panel grande se vería como una sacudida.
        readonly property bool calm: root.depth > 120

        target: root.open ? 1 : 0
        stiffness: calm ? 170 : root.open ? 210 : 230
        damping: calm ? 26 : root.open ? 21 : 30
    }

    Shape {
        anchors.fill: parent
        visible: root.out > 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.background
            strokeWidth: -1

            PathSvg {
                path: Geometry.panel({
                    side: root.side,
                    width: root.width,
                    height: root.height,
                    line: root.line,
                    start: root.start,
                    length: root.length,
                    out: root.out,
                    base: root.onBar ? 0 : Math.min(2, root.info.edge),
                    startWall: root.startWall,
                    endWall: root.endWall,
                    flushStart: root.flushStart,
                    flushEnd: root.flushEnd,
                    curve: 10,
                    spill: 12,
                    corner: root.info.corner
                })
            }
        }
    }

    Item {
        id: box

        x: root.horizontal ? root.start : root.side === "left" ? root.line : root.width - root.line - root.out
        y: !root.horizontal ? root.start : root.side === "top" ? root.line : root.height - root.line - root.out
        width: root.horizontal ? root.length : root.out
        height: root.horizontal ? root.out : root.length
        clip: true
        visible: root.open || root.out > 0.5

        // Un clic dentro del panel no llega al fondo, que lo cerraría.
        MouseArea {
            anchors.fill: parent
            enabled: root.clickable
            acceptedButtons: Qt.AllButtons
        }

        // Pegado al filo que avanza, y visible solo cuando ya hay sitio.
        Item {
            id: holder

            // Lo mira PanelFrame para no dibujar su propio recuadro.
            readonly property bool fusedHost: true

            x: root.side === "left" ? box.width - width : 0
            y: root.side === "top" ? box.height - height : 0
            width: root.horizontal ? root.length : root.contentWidth
            height: root.horizontal ? root.contentHeight : root.length
            opacity: Math.min(1, Math.max(0, (root.progress - 0.3) / 0.45))
        }
    }
}
