import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

// Marco que rodea el área de ventanas; en la pantalla de la barra, la barra hace de borde superior.
PanelWindow {
    id: root

    // Lado donde está la barra (vacío si esta pantalla no la tiene) y lo que ocupa.
    property string side: ""
    property int size: 0
    readonly property int edge: Settings.frame

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Bajo las ventanas y a pantalla completa: no hace falta máscara ni reservar espacio, y la barra queda por encima.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-frame"

    // El borde del lado de la barra crece y mengua con ella cuando se esconde, para que se vayan a la vez.
    readonly property real bar: edge + (size - edge) * (1 - Settings.barHidden)
    readonly property real insetL: side === "left" ? bar : edge
    readonly property real insetT: side === "top" ? bar : edge
    readonly property real insetR: side === "right" ? bar : edge
    readonly property real insetB: side === "bottom" ? bar : edge

    FrameRing {
        anchors.fill: parent
        insetL: root.insetL
        insetT: root.insetT
        insetR: root.insetR
        insetB: root.insetB
    }
}
