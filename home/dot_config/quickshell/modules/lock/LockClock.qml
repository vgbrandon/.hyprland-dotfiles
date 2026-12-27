import QtQuick
import Quickshell
import qs.components
import qs.services

// Hora y fecha de la pantalla de bloqueo.
Column {
    id: root

    spacing: 2

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    MonoText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatTime(clock.date, Settings.use24h ? "HH:mm" : "h:mm AP")
        font.pixelSize: 40
        font.weight: Font.Light
    }

    MonoText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.locale("es_ES").toString(clock.date, "dddd, d 'de' MMMM").toLowerCase()
        color: Qt.rgba(1, 1, 1, 0.6)
        font.pixelSize: 12
    }
}
