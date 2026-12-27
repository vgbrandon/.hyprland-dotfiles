import QtQuick

// Interruptor de píldora para las ventanas de ajustes.
Rectangle {
    id: root

    property bool checked: false

    signal toggled

    width: 38
    height: 20
    radius: height / 2
    color: checked ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.12)
    border.width: 1
    border.color: checked ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

    Behavior on color { ColorAnimation { duration: 140 } }

    Rectangle {
        x: root.checked ? parent.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: root.checked ? "#1a1b26" : "#ffffff"

        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.toggled() }
}
