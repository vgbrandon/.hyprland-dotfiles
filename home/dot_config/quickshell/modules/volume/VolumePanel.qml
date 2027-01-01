import QtQuick
import qs.components
import qs.services

// Indicador de volumen; el fondo es el propio marco.
Item {
    id: root

    property string from: "bottom"
    readonly property bool horizontal: from === "top" || from === "bottom"
    readonly property real track: 4

    implicitWidth: horizontal ? 250 : 48
    implicitHeight: horizontal ? 48 : 210

    MonoText {
        x: root.horizontal ? 14 : Math.round((root.width - width) / 2)
        y: root.horizontal ? Math.round((root.height - height) / 2) : 14
        text: Audio.icon
        color: Audio.muted ? Qt.rgba(1, 1, 1, 0.45) : "#ffffff"
        font.pixelSize: 18
    }

    MonoText {
        width: root.horizontal ? 34 : root.width
        x: root.horizontal ? root.width - width - 14 : 0
        y: root.horizontal ? Math.round((root.height - height) / 2) : root.height - height - 12
        horizontalAlignment: root.horizontal ? Text.AlignRight : Text.AlignHCenter
        text: Math.round(Audio.volume * 100)
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 11
    }

    Item {
        id: bar

        x: root.horizontal ? 46 : Math.round((root.width - root.track) / 2)
        y: root.horizontal ? Math.round((root.height - root.track) / 2) : 46
        width: root.horizontal ? root.width - 46 - 56 : root.track
        height: root.horizontal ? root.track : root.height - 46 - 40

        Rectangle {
            anchors.fill: parent
            radius: root.track / 2
            color: Qt.rgba(1, 1, 1, 0.2)
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: root.horizontal ? parent.width * Audio.volume : parent.width
            height: root.horizontal ? parent.height : parent.height * Audio.volume
            radius: root.track / 2
            color: Audio.muted ? Qt.rgba(1, 1, 1, 0.3) : "#7aa2f7"

            Behavior on width { NumberAnimation { duration: 90 } }
            Behavior on height { NumberAnimation { duration: 90 } }
        }
    }
}
