import QtQuick
import qs.services

// Interruptor en texto: off / on, con el estado activo en azul.
Row {
    id: root

    property bool checked: false
    property string offText: "off"
    property string onText: "on"

    signal toggled

    spacing: 6

    MonoText { text: root.offText; color: root.checked ? Theme.fg(0.45) : Theme.text }
    MonoText { text: "/"; color: Theme.fg(0.45) }
    MonoText { text: root.onText; color: root.checked ? Theme.accent : Theme.fg(0.45) }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.toggled() }
}
