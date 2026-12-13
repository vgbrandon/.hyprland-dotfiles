import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Ventana a pantalla completa: un clic fuera del panel lo cierra, y el panel se coloca bajo la caja de la barra.
PanelWindow {
    id: root

    // Caja de la barra sobre la que se abre, y el contenedor de la barra para no salirse de ella.
    required property Item target
    required property Item bar
    property real contentWidth: 0
    property real contentHeight: 0
    default property alias content: holder.data

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.visible = false

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: root.visible = false
        }

        Item {
            id: holder

            // Centrado bajo la caja; si no cabe se corre hasta el borde de la barra. La barra empieza en los márgenes de Hyprland.
            x: Math.round(HyprGaps.left + Math.max(0, Math.min(root.bar.width - width, (root.target.x, root.target.mapToItem(root.bar, 0, 0).x) + root.target.width / 2 - width / 2)))
            // Bajo el borde de la barra, a medio camino entre el gap interior y el exterior de Hyprland.
            y: Math.round(HyprGaps.top + root.bar.height + (HyprGaps.inner + HyprGaps.top) / 2)
            width: root.contentWidth
            height: root.contentHeight

            // Evita que un clic dentro del panel llegue al fondo y lo cierre.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }
        }
    }
}
