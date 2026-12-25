import QtQuick

// Interruptor en texto: off / on, con el estado activo en azul.
Row {
    id: root

    property bool checked: false
    property string offText: "off"
    property string onText: "on"

    signal toggled

    spacing: 6

    MonoText { text: root.offText; color: root.checked ? Qt.rgba(1, 1, 1, 0.45) : "#ffffff" }
    MonoText { text: "/"; color: Qt.rgba(1, 1, 1, 0.45) }
    MonoText { text: root.onText; color: root.checked ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45) }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.toggled() }
}
