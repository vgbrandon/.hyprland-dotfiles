import QtQuick
import Quickshell
import qs.services

// Popup de la barra: se declara junto a ella, pero se dibuja en la ventana del marco, del que sale.
// Es un Scope para que `visible` siga siendo el estado lógico mientras el panel termina de replegarse.
Scope {
    id: root

    // Caja de la barra sobre la que se abre, y el marco de su pantalla.
    required property Item target
    property var info: null
    property alias contentWidth: slot.contentWidth
    property alias contentHeight: slot.contentHeight
    default property alias content: slot.content
    property bool visible: false

    // Mientras la pantalla aún no tiene marco.
    FrameInfo { id: idle }

    FrameSlot {
        id: slot

        parent: root.info?.area ?? null
        info: root.info ?? idle
        side: Settings.shownSide
        open: root.visible
        onDismissed: root.visible = false

        // Centrado en el botón; si queda cerca de una esquina se pega a ese costado.
        center: {
            // Se recalcula cada vez que se abre: mapToItem no avisa de cambios.
            void root.visible;
            const c = root.target.mapToItem(null, root.target.width / 2, root.target.height / 2);
            return horizontal ? c.x : c.y;
        }
        readonly property real snap: 32
        readonly property real half: (horizontal ? contentWidth : contentHeight) / 2
        flushStart: center - half - startWall < snap
        flushEnd: !flushStart && endWall - center - half < snap
    }
}
