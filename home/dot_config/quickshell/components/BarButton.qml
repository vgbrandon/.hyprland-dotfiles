import QtQuick
import qs.services

Item {
    id: root

    property string text
    property int fontSize: 13
    property int radius: 0
    // Un glifo suelto desborda su avance: ahí manda el rectángulo de tinta, no el avance.
    property bool icon: false
    property bool active: false
    property color textColor: Qt.rgba(1, 1, 1, 0.55)
    property bool pulse: false
    // Oculto no ocupa sitio en la barra.
    property bool shown: true

    signal clicked

    implicitHeight: 24
    // Los botones van pegados en celdas; el texto lleva este margen lateral.
    readonly property real padding: 12

    // En texto, tightBoundingRect.width sobrestima el borde derecho; el margen izquierdo (x) se repite a la derecha.
    readonly property real inkWidth: icon ? metrics.tightBoundingRect.width : metrics.advanceWidth - metrics.tightBoundingRect.x * 2

    // En una barra vertical el texto se apila en líneas derechas (21:18 → 21 / 18) en vez de girarlo.
    readonly property bool stacked: Settings.vertical && !icon
    readonly property string stackedText: text.split(/[ :]+/).filter(part => part !== "").join("\n")

    visible: shown
    implicitWidth: !shown ? 0 : icon ? implicitHeight : stacked ? Math.max(implicitHeight, Math.round(stackLabel.implicitHeight + 14)) : Math.max(implicitHeight, Math.round(inkWidth + padding * 2))

    TextMetrics {
        id: metrics
        font: label.font
        text: root.text
    }

    Rectangle {
        id: box

        anchors.fill: parent
        color: Qt.rgba(1, 1, 1, tap.pressed || root.active ? 0.1 : 0.05)
        opacity: hover.hovered || root.active ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    // Fuera de la caja: ella se oculta sin hover, el texto no.
    Text {
        id: label

        // Centrado por la tinta del texto: centrar por su caja deja el margen lateral de cada carácter.
        visible: !root.stacked
        x: Math.round((root.width - root.inkWidth) / 2 - metrics.tightBoundingRect.x)
        y: Math.round((root.height - metrics.tightBoundingRect.height) / 2 - label.baselineOffset - metrics.tightBoundingRect.y)
        text: root.text
        color: root.textColor
        opacity: 1
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: root.fontSize
        font.hintingPreference: Font.PreferNoHinting

        transform: Rotation {
            origin.x: root.width / 2 - label.x
            origin.y: root.height / 2 - label.y
            angle: root.icon ? Settings.iconRotation : 0
        }
    }

    Text {
        id: stackLabel

        visible: root.stacked
        anchors.centerIn: parent
        rotation: Settings.iconRotation
        horizontalAlignment: Text.AlignHCenter
        text: root.stackedText
        color: root.textColor
        opacity: label.opacity
        font: label.font
    }

    SequentialAnimation {
        running: root.pulse
        loops: Animation.Infinite
        onRunningChanged: if (!running) label.opacity = 1

        NumberAnimation { target: label; property: "opacity"; to: 0.45; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { target: label; property: "opacity"; to: 1; duration: 700; easing.type: Easing.InOutSine }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: tap
        onTapped: root.clicked()
    }
}
