import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Popup de la barra fusionado con ella: sale deslizándose de la barra y un clic fuera lo cierra.
// Es un Scope para que `visible` siga siendo el estado lógico mientras la ventana espera a que termine el repliegue.
Scope {
    id: root

    required property var screen
    // Caja de la barra sobre la que se abre, y el contenedor de la barra.
    required property Item target
    required property Item bar
    property real contentWidth: 0
    property real contentHeight: 0
    default property alias content: holder.data
    property bool visible: false
    // 1 escondido tras la barra, 0 en su sitio.
    property real slide: 1

    onVisibleChanged: {
        slideAnim.stop();
        slideAnim.to = visible ? 0 : 1;
        slideAnim.duration = visible ? 200 : 160;
        slideAnim.easing.type = visible ? Easing.OutCubic : Easing.InCubic;
        slideAnim.start();
    }

    NumberAnimation { id: slideAnim; target: root; property: "slide" }

    PanelWindow {
        id: win

        screen: root.screen
        visible: root.visible || root.slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con la barra.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        readonly property string side: Settings.shownSide
        readonly property real band: Settings.barHeight

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.visible = false

            MouseArea {
                anchors.fill: parent
                enabled: root.visible
                acceptedButtons: Qt.AllButtons
                onClicked: root.visible = false
            }

            // Recortado a partir de la barra: el panel asoma por detrás de ella y no por delante.
            Item {
                id: area

                x: win.side === "left" ? win.band : 0
                y: win.side === "top" ? win.band : 0
                width: win.width - (Settings.vertical ? win.band : 0)
                height: win.height - (Settings.vertical ? 0 : win.band)
                clip: true

                Item {
                    id: holder

                    // Centro del botón en coordenadas de pantalla (la ventana de la barra la ocupa entera); vale con la barra girada.
                    readonly property point center: {
                        // Se recalcula cada vez que se abre: mapToItem no avisa de cambios.
                        void root.visible;
                        const c = root.target.mapToItem(null, root.target.width / 2, root.target.height / 2);
                        return Qt.point(c.x, c.y);
                    }
                    // Marca para que el panel de dentro sepa que va fundido con la barra.
                    readonly property bool fusedHost: true
                    readonly property real away: root.slide * (Settings.vertical ? width : height)
                    // Centrado en el botón; si queda cerca de una esquina se pega a ese marco lateral.
                    readonly property real span: Settings.vertical ? win.height : win.width
                    readonly property real extent: Settings.vertical ? height : width
                    readonly property real first: Settings.frame
                    readonly property real last: span - Settings.frame - extent
                    readonly property real centered: (Settings.vertical ? center.y : center.x) - extent / 2
                    readonly property real snap: 32
                    readonly property bool flushStart: centered - first < snap
                    readonly property bool flushEnd: !flushStart && last - centered < snap
                    readonly property real along: flushStart ? first : flushEnd ? last : centered
                    // Pegado a la barra; con slide a 1 queda del todo dentro de ella.
                    readonly property real across: win.side === "left" ? win.band - root.slide * width
                        : win.side === "right" ? win.width - win.band - width + root.slide * width
                        : win.side === "bottom" ? win.height - win.band - height + root.slide * height
                        : win.band - root.slide * height
                    x: Math.round(Settings.vertical ? across : along) - area.x
                    y: Math.round(Settings.vertical ? along : across) - area.y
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
    }
}
