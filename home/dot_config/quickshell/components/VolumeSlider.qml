import QtQuick

// Barra de volumen: clic o arrastre fijan el valor (0..1).
Item {
    id: root

    property real value: 0
    property bool muted: false

    signal moved(real value)

    implicitHeight: 20

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Qt.rgba(1, 1, 1, 0.1)

        Rectangle {
            width: Math.max(track.height, track.width * root.value)
            height: parent.height
            radius: parent.radius
            color: root.muted ? Qt.rgba(1, 1, 1, 0.3) : "#7aa2f7"

            Behavior on width { enabled: !drag.active; NumberAnimation { duration: 90 } }
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }

    Rectangle {
        x: Math.round((root.width - width) * root.value)
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: "#ffffff"
        // El círculo solo aparece con el cursor encima.
        opacity: hover.hovered || drag.active ? 1 : 0
        scale: drag.active ? 1.2 : hover.hovered ? 1 : 0.6

        Behavior on opacity { NumberAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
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
