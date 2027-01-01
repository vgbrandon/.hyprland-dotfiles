import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import "geometry.js" as Geometry

// Marco que rodea el área de ventanas. Los paneles que salen de él son parte del mismo trazado, así que no hay unión que alinear.
PanelWindow {
    id: root

    // Lado donde está la barra (vacío si esta pantalla no la tiene) y lo que ocupa.
    property string side: ""
    property int size: 0

    property alias launcher: launcherSlot.content
    property alias launcherSide: launcherSlot.side
    property alias launcherOpen: launcherSlot.open
    signal dismissed

    // hasFullscreen también cuenta las ventanas maximizadas, que sí dejan ver el marco.
    readonly property bool fullscreen: (Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false)
        && ToplevelManager.toplevels.values.some(t => t.fullscreen && t.screens.includes(screen))
    readonly property int edge: fullscreen ? 0 : Settings.frame

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Top queda tapada por las apps a pantalla completa; solo sube sobre ellas mientras haya un panel fuera.
    WlrLayershell.layer: fullscreen && (launcherOpen || launcherSlot.progress > 0) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "quickshell-frame"
    WlrLayershell.keyboardFocus: launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // Cubre toda la pantalla: sin la máscara se quedaría con los clics del escritorio.
    mask: launcherOpen ? null : passthrough

    Region { id: passthrough }

    // El borde del lado de la barra crece y mengua con ella cuando se esconde, para que se vayan a la vez.
    readonly property real bar: edge + (size - edge) * (1 - Settings.barHidden)

    function inset(name) {
        return !fullscreen && side === name ? bar : edge;
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.launcherOpen
        onClicked: root.dismissed()
    }

    Item {
        id: area

        anchors.fill: parent

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "#1a1b26"
                strokeWidth: -1
                fillRule: ShapePath.OddEvenFill

                PathSvg {
                    path: Geometry.frame({
                        width: area.width,
                        height: area.height,
                        left: root.inset("left"),
                        top: root.inset("top"),
                        right: root.inset("right"),
                        bottom: root.inset("bottom"),
                        radius: root.fullscreen ? 0 : HyprGaps.rounding + HyprGaps.top - Settings.frame,
                        curve: 10,
                        spill: 12,
                        bar: {
                            side: root.fullscreen ? "" : root.side,
                            // En movimiento la barra cae en píxeles fraccionarios: 1 px de solape evita la rendija.
                            size: Math.max(0, root.size * (1 - Settings.barHidden) - (Settings.barHidden > 0 ? 1 : 0))
                        },
                        panels: [launcherSlot.shape]
                    })
                }
            }
        }

        FrameSlot {
            id: launcherSlot

            edge: root.inset(side)
            // El aro cuenta como parte del panel, salvo si sale de la barra.
            overlap: root.side === side ? 0 : root.edge
        }
    }
}
