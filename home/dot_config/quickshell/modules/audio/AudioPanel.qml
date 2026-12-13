import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

Rectangle {
    id: root

    readonly property int padding: 10

    implicitWidth: 360
    implicitHeight: column.y + column.height + padding
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    component Heading: Text {
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 1.5
        leftPadding: 8
        topPadding: 6
        bottomPadding: 6
    }

    // Icono (silencia), barra y porcentaje de un nodo.
    component VolumeRow: Item {
        id: vrow

        required property var node
        property string glyph: ""
        property string mutedGlyph: ""
        readonly property real volume: node?.audio?.volume ?? 0
        readonly property bool muted: node?.audio?.muted ?? false

        width: parent.width
        height: 34

        BarButton {
            id: muteButton

            x: 4
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 28
            radius: Math.max(0, HyprGaps.rounding - 2)
            fontSize: 15
            icon: true
            text: vrow.muted ? vrow.mutedGlyph : vrow.glyph
            textColor: vrow.muted ? "#f7768e" : "#ffffff"
            onClicked: Audio.toggleMute(vrow.node)
        }

        VolumeSlider {
            anchors.left: muteButton.right
            anchors.leftMargin: 10
            anchors.right: percent.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            value: vrow.volume
            muted: vrow.muted
            onMoved: v => Audio.setVolume(vrow.node, v)
        }

        Text {
            id: percent

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            horizontalAlignment: Text.AlignRight
            text: Math.round(vrow.volume * 100) + "%"
            color: vrow.muted ? Qt.rgba(1, 1, 1, 0.4) : "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
        }
    }

    // Dispositivo seleccionable; el predeterminado queda sombreado.
    component DeviceRow: Rectangle {
        id: drow

        required property var node
        required property bool current
        signal picked

        width: parent.width
        height: 34
        radius: Math.max(0, HyprGaps.rounding - root.padding + 2)
        color: current ? Qt.rgba(0.48, 0.64, 0.97, 0.16) : Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.06 : 0)
        border.width: current ? 1 : 0
        border.color: Qt.rgba(0.48, 0.64, 0.97, 0.6)

        Behavior on color { ColorAnimation { duration: 100 } }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: drow.node.description || drow.node.nickname || drow.node.name
            elide: Text.ElideRight
            color: "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: tap
            onTapped: drow.picked()
        }
    }

    Column {
        id: column

        x: root.padding
        y: root.padding
        width: parent.width - root.padding * 2
        spacing: 2

        Heading { text: "SALIDA" }

        VolumeRow {
            node: Audio.sink
            glyph: "󰕾"
            mutedGlyph: "󰝟"
        }

        Repeater {
            model: Audio.sinks

            DeviceRow {
                required property var modelData

                width: column.width
                node: modelData
                current: modelData === Audio.sink
                onPicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }

        Heading {
            text: "ENTRADA"
            topPadding: 14
        }

        VolumeRow {
            node: Audio.source
            glyph: "󰍬"
            mutedGlyph: "󰍭"
        }

        Repeater {
            model: Audio.sources

            DeviceRow {
                required property var modelData

                width: column.width
                node: modelData
                current: modelData === Audio.source
                onPicked: Pipewire.preferredDefaultAudioSource = modelData
            }
        }

        Heading {
            visible: Audio.streams.length > 0
            text: "APLICACIONES"
            topPadding: 14
        }

        Repeater {
            model: Audio.streams

            Column {
                id: app

                required property var modelData

                width: column.width

                Text {
                    leftPadding: 8
                    width: parent.width
                    text: Audio.label(app.modelData)
                    elide: Text.ElideRight
                    color: Qt.rgba(1, 1, 1, 0.7)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                VolumeRow {
                    node: app.modelData
                    glyph: "󰕾"
                    mutedGlyph: "󰝟"
                }
            }
        }
    }
}
