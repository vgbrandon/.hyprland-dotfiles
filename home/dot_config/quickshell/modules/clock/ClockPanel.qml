import QtQuick
import qs.components

PanelFrame {
    id: root

    property date now: new Date()

    function refresh() {
        now = new Date();
    }

    Item {
        width: parent.width
        height: 104

        MonoText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 22
            text: Qt.formatTime(root.now, "HH:mm:ss")
            font.pixelSize: 36
            font.bold: true
        }

        MonoText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 72
            text: root.now.toLocaleDateString(Qt.locale(), "dddd d MMMM").toLowerCase()
            color: Qt.rgba(1, 1, 1, 0.45)
        }
    }
}
