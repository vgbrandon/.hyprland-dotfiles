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

            // Centro del botón en coordenadas de pantalla (la ventana de la barra la ocupa entera); vale con la barra girada.
            readonly property point center: {
                // Se recalcula cada vez que se abre: mapToItem no avisa de cambios.
                void root.visible;
                const c = root.target.mapToItem(null, root.target.width / 2, root.target.height / 2);
                return Qt.point(c.x, c.y);
            }
            // Pegado a la barra y centrado en el botón; si no cabe se corre hasta el margen de Hyprland.
            readonly property real along: Settings.vertical
                ? Math.max(HyprGaps.top, Math.min(root.screen.height - height - HyprGaps.bottom, center.y - height / 2))
                : Math.max(HyprGaps.left, Math.min(root.screen.width - width - HyprGaps.right, center.x - width / 2))
            readonly property real across: Settings.shownSide === "left" ? root.bar.height + Settings.frame
                : Settings.shownSide === "right" ? root.screen.width - root.bar.height - Settings.frame - width
                : Settings.shownSide === "bottom" ? root.screen.height - root.bar.height - Settings.frame - height
                : root.bar.height + Settings.frame
            x: Math.round(Settings.vertical ? across : along)
            y: Math.round(Settings.vertical ? along : across)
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
