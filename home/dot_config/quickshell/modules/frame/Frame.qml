import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

// Ventana única de cada pantalla: el marco que rodea el área de ventanas y todos los paneles que salen de él (ver FrameSlot).
PanelWindow {
    id: root

    // Lado donde está la barra (vacío si esta pantalla no la tiene) y lo que ocupa.
    property string side: ""
    property int size: 0
    // Hay algo fuera que no es un FrameSlot (el visualizador).
    property bool busy: false
    default property alias panels: area.data
    readonly property alias info: info

    // hasFullscreen también cuenta las ventanas maximizadas, que sí dejan ver el marco.
    readonly property bool fullscreen: (Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false)
        && ToplevelManager.toplevels.values.some(t => t.fullscreen && t.screens.includes(screen))

    FrameInfo {
        id: info

        area: area
        side: root.fullscreen ? "" : root.side
        edge: root.fullscreen ? 0 : Settings.frame
        corner: root.fullscreen ? 0 : HyprGaps.rounding + HyprGaps.top - Settings.frame
        // El borde del lado de la barra crece y mengua con ella cuando se esconde, para que se vayan a la vez.
        band: Settings.frame + (root.size - Settings.frame) * (1 - Settings.barHidden)
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Top queda tapada por las apps a pantalla completa; solo sube sobre ellas mientras haya un panel fuera.
    WlrLayershell.layer: fullscreen && (info.modal || info.out || busy) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "quickshell-frame"
    WlrLayershell.keyboardFocus: info.modal ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Cubre toda la pantalla: sin la máscara se quedaría con los clics del escritorio. La barra siempre recibe los suyos.
    mask: Region {
        width: info.modal ? root.width : 0
        height: info.modal ? root.height : 0

        Region {
            readonly property bool vertical: info.side === "left" || info.side === "right"
            x: info.side === "right" ? root.width - info.band : 0
            y: info.side === "bottom" ? root.height - info.band : 0
            width: info.side === "" ? 0 : vertical ? info.band : root.width
            height: info.side === "" ? 0 : vertical ? root.height : info.band
            intersection: Intersection.Subtract
        }

        Region { item: info.clickable }
    }

    FrameRing {
        anchors.fill: parent
        insetL: info.inset("left")
        insetT: info.inset("top")
        insetR: info.inset("right")
        insetB: info.inset("bottom")
        radius: info.corner
        barSide: info.side
        // En movimiento la barra cae en píxeles fraccionarios: 1 px de solape evita la rendija.
        barSize: Math.max(0, root.size * (1 - Settings.barHidden) - (Settings.barHidden > 0 ? 1 : 0))
    }

    MouseArea {
        anchors.fill: parent
        enabled: info.modal
        acceptedButtons: Qt.AllButtons
        onClicked: info.dismiss()
    }

    Item {
        id: area

        anchors.fill: parent
    }
}
