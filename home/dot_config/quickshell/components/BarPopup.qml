import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

PopupWindow {
    id: root

    // Caja de la barra sobre la que se abre, y el contenedor de la barra para no salirse de ella.
    required property Item target
    required property Item bar
    default property alias content: holder.data

    anchor.item: target
    // Centrado bajo la caja; si no cabe se corre hasta el borde de la barra.
    anchor.rect.x: Math.max(0, Math.min(bar.width - width, target.x + target.width / 2 - width / 2)) - target.x
    // Bajo el borde de la barra (no de la caja), a medio camino entre el gap interior y el exterior de Hyprland.
    anchor.rect.y: target.height + (bar.height - target.height) / 2 + Math.round((HyprGaps.inner + HyprGaps.top) / 2)
    anchor.rect.width: 0
    anchor.rect.height: 0
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    color: "transparent"

    Item {
        id: holder
        anchors.fill: parent
    }

    HyprlandFocusGrab {
        windows: [root]
        active: root.visible
        onCleared: root.visible = false
    }
}
