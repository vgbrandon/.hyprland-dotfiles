import QtQuick
import qs.services

Rectangle {
    id: root

    property date now: new Date()

    // Semana ISO: la del jueves de esa semana.
    readonly property int week: {
        const d = new Date(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()));
        d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7));
        return Math.ceil(((d - Date.UTC(d.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    readonly property int dayOfYear: Math.round((new Date(now.getFullYear(), now.getMonth(), now.getDate()) - new Date(now.getFullYear(), 0, 0)) / 86400000)

    function refresh() {
        now = new Date();
    }

    implicitWidth: 240
    implicitHeight: column.height + 32
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.07)

    Column {
        id: column

        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm:ss")
            color: "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 32
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM yyyy")
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Semana " + root.week + "  ·  Día " + root.dayOfYear
            color: Qt.rgba(1, 1, 1, 0.45)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
        }
    }
}
