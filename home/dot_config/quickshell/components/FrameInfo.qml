import QtQuick
import qs.services

// Medidas del marco de una pantalla y los paneles que salen de él.
QtObject {
    id: root

    // Lado donde está la barra (vacío si no la hay) y lo que ocupa ahora.
    property string side: ""
    property real band: Settings.barHeight
    property real edge: Settings.frame
    property real corner: HyprGaps.rounding + HyprGaps.top - Settings.frame
    // Donde se dibujan los paneles declarados fuera de la ventana del marco (los popups de la barra).
    property Item area: null

    property var slots: []
    readonly property bool modal: slots.some(s => s && s.modal && s.open)
    readonly property bool out: slots.some(s => s && s.out > 0)
    // Panel que recibe clics sin adueñarse del resto de la pantalla.
    readonly property Item clickable: slots.find(s => s && s.clickable && !s.modal)?.region ?? null

    function inset(name) {
        return side === name ? band : edge;
    }

    function add(slot) {
        slots = slots.concat([slot]);
    }

    function remove(slot) {
        slots = slots.filter(s => s && s !== slot);
    }

    function dismiss() {
        for (const s of slots) {
            if (s && s.modal && s.open)
                s.dismissed();
        }
    }
}
