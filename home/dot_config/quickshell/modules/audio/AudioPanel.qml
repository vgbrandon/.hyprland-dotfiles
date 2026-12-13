import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.components
import qs.services

Rectangle {
    id: root

    // 0 salida, 1 entrada, 2 aplicaciones.
    property int tab: 0
    readonly property bool input: tab === 1
    readonly property var node: input ? Audio.source : Audio.sink
    readonly property real volume: node?.audio?.volume ?? 0
    readonly property bool muted: node?.audio?.muted ?? false

    readonly property int margin: 10

    implicitWidth: 340
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    // Las líneas separadoras llegan de lado a lado del marco.
    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    component Heading: Text {
        leftPadding: 16
        topPadding: 10
        bottomPadding: 6
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 1.5
    }

    component VolumeRow: Item {
        id: vrow

        required property var node
        property string glyph: "󰕾"
        property string mutedGlyph: "󰝟"
        property bool showPercent: true
        readonly property real volume: node?.audio?.volume ?? 0
        readonly property bool muted: node?.audio?.muted ?? false

        width: parent ? parent.width : 0
        height: 36

        BarButton {
            id: mute

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 26
            radius: 8
            fontSize: 15
            icon: true
            text: vrow.muted ? vrow.mutedGlyph : vrow.glyph
            textColor: vrow.muted ? "#f7768e" : "#ffffff"
            onClicked: Audio.toggleMute(vrow.node)
        }

        VolumeSlider {
            anchors.left: mute.right
            anchors.leftMargin: 10
            anchors.right: percent.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            value: vrow.volume
            muted: vrow.muted
            onMoved: v => Audio.setVolume(vrow.node, v)
        }

        Text {
            id: percent

            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: vrow.showPercent ? 36 : 0
            visible: vrow.showPercent
            horizontalAlignment: Text.AlignRight
            text: Math.round(vrow.volume * 100) + "%"
            color: vrow.muted ? Qt.rgba(1, 1, 1, 0.4) : "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
        }
    }

    // El dispositivo predeterminado lleva el punto relleno.
    component DeviceRow: Rectangle {
        id: drow

        required property var node
        required property bool current
        signal picked

        width: parent ? parent.width : 0
        height: 30
        color: Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.05 : 0)

        Behavior on color { ColorAnimation { duration: 100 } }

        Rectangle {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: drow.current ? "#7aa2f7" : "transparent"
            border.width: 1
            border.color: drow.current ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.3)
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 34
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: Audio.name(drow.node)
            elide: Text.ElideRight
            color: drow.current ? "#ffffff" : Qt.rgba(1, 1, 1, 0.65)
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

    Rectangle {
        id: frame

        x: root.margin
        y: root.margin
        width: parent.width - root.margin * 2
        height: column.height + 2
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            id: column

            x: 1
            y: 1
            width: parent.width - 2

            Item {
                width: parent.width
                height: 56

                // Recorta el resaltado a las esquinas redondeadas del selector.
                ClippingRectangle {
                    x: 12
                    y: 12
                    width: parent.width - 24
                    height: 32
                    radius: 8
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.12)

                    Rectangle {
                        x: root.tab * width
                        width: parent.width / 3
                        height: parent.height
                        color: Qt.rgba(0.48, 0.64, 0.97, 0.15)

                        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }

                    Row {
                        anchors.fill: parent

                        Repeater {
                            model: ["Salida", "Entrada", "Apps"]

                            Item {
                                id: segment

                                required property string modelData
                                required property int index
                                readonly property bool selected: root.tab === index

                                width: parent.width / 3
                                height: parent.height

                                Rectangle {
                                    anchors.fill: parent
                                    color: Qt.rgba(1, 1, 1, segment.selected ? 0 : segmentHover.hovered ? 0.04 : 0)

                                    Behavior on color { ColorAnimation { duration: 100 } }
                                }

                                Rectangle {
                                    visible: segment.index > 0
                                    width: 1
                                    height: parent.height
                                    color: Qt.rgba(1, 1, 1, 0.12)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: segment.modelData
                                    color: segment.selected ? "#ffffff" : Qt.rgba(1, 1, 1, 0.5)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                }

                                HoverHandler {
                                    id: segmentHover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: root.tab = segment.index
                                }
                            }
                        }
                    }
                }
            }

            Separator {}

            Column {
                width: parent.width
                visible: root.tab < 2

                Item {
                    width: parent.width
                    height: 70

                    Text {
                        x: 16
                        y: 14
                        width: parent.width - 100
                        text: Audio.name(root.node)
                        elide: Text.ElideRight
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        y: 8
                        text: Math.round(root.volume * 100) + "%"
                        color: root.muted ? Qt.rgba(1, 1, 1, 0.35) : "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 20
                        font.bold: true
                    }

                    VolumeRow {
                        y: 32
                        node: root.node
                        glyph: root.input ? "󰍬" : "󰕾"
                        mutedGlyph: root.input ? "󰍭" : "󰝟"
                        showPercent: false
                    }
                }

                Separator {}

                Heading { text: "DISPOSITIVOS" }

                Repeater {
                    model: root.input ? Audio.sources : Audio.sinks

                    DeviceRow {
                        required property var modelData

                        width: column.width
                        node: modelData
                        current: modelData === root.node
                        onPicked: {
                            if (root.input)
                                Pipewire.preferredDefaultAudioSource = modelData;
                            else
                                Pipewire.preferredDefaultAudioSink = modelData;
                        }
                    }
                }

                Item { width: 1; height: 6 }
            }

            Column {
                width: parent.width
                visible: root.tab === 2

                Item { width: 1; height: 8 }

                Repeater {
                    model: Audio.streams

                    Column {
                        id: app

                        required property var modelData

                        width: column.width

                        Text {
                            leftPadding: 16
                            width: parent.width
                            text: Audio.label(app.modelData)
                            elide: Text.ElideRight
                            color: Qt.rgba(1, 1, 1, 0.7)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }

                        VolumeRow { node: app.modelData }
                    }
                }

                Text {
                    visible: Audio.streams.length === 0
                    leftPadding: 16
                    topPadding: 6
                    bottomPadding: 10
                    text: "Nada está sonando"
                    color: Qt.rgba(1, 1, 1, 0.4)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }

                Item { width: 1; height: 4 }
            }
        }
    }
}
