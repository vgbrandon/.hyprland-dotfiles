import QtQuick
import qs.services

// Deslizador fino con marca vertical: clic o arrastre fijan el valor (0..1).
Item {
    id: root

    property real value: 0
    property bool muted: false

    signal moved(real value)

    implicitHeight: 18

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 2
        color: Theme.fg(0.2)
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: root.width * root.value
        height: 2
        color: root.muted ? Theme.fg(0.3) : Theme.accent

        Behavior on width { enabled: !drag.active; NumberAnimation { duration: 90 } }
    }

    Rectangle {
        x: Math.round((root.width - width) * root.value)
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 12
        radius: 1
        color: root.muted ? Theme.fg(0.3) : Theme.accent
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    function at(x) {
        root.moved(Math.max(0, Math.min(1, x / root.width)));
    }

    TapHandler {
        onTapped: point => root.at(point.position.x)
    }

    DragHandler {
        id: drag
        yAxis.enabled: false
        xAxis.enabled: false
        onCentroidChanged: if (active) root.at(centroid.position.x)
    }
}
