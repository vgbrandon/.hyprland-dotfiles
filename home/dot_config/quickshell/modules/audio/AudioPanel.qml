import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

PanelFrame {
    id: root

    // 0 salida, 1 entrada, 2 aplicaciones.
    property int tab: 0
    readonly property bool input: tab === 1
    readonly property var node: input ? Audio.source : Audio.sink
    readonly property real volume: node?.audio?.volume ?? 0
    readonly property bool muted: node?.audio?.muted ?? false

    component Heading: MonoText {
        leftPadding: 18
        topPadding: 12
        bottomPadding: 6
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 10
    }

    component VolumeRow: Item {
        id: vrow

        required property var node
        readonly property real volume: node?.audio?.volume ?? 0
        readonly property bool muted: node?.audio?.muted ?? false

        width: parent ? parent.width : 0
        height: 34

        VolumeSlider {
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.right: percent.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            value: vrow.volume
            muted: vrow.muted
            onMoved: v => Audio.setVolume(vrow.node, v)
        }

        MonoText {
            id: percent

            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            horizontalAlignment: Text.AlignRight
            text: Math.round(vrow.volume * 100) + "%"
            color: vrow.muted ? Qt.rgba(1, 1, 1, 0.45) : "#ffffff"
            font.pixelSize: 11

            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Audio.toggleMute(vrow.node) }
        }
    }

    // El dispositivo predeterminado lleva la barra vertical.
    component DeviceRow: Item {
        id: drow

        required property var node
        required property bool current
        signal picked

        width: parent ? parent.width : 0
        height: 34

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(1, 1, 1, tap.pressed ? 0.08 : hover.hovered ? 0.04 : 0)
        }

        SelectBar { visible: drow.current }

        MonoText {
            anchors.left: parent.left
            anchors.leftMargin: 24
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: Audio.name(drow.node)
            elide: Text.ElideRight
            color: drow.current ? "#7aa2f7" : "#ffffff"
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

    // Sonido activo o silenciado.
    PanelHead {
        title: "audio"
        switchable: true
        checked: !Audio.muted
        onToggled: Audio.toggleMute(Audio.sink)
    }

    Sep {}

    // Pestañas en fila propia, centradas; la elegida lleva una línea bajo el texto.
    Item {
        width: parent.width
        height: 38

        Row {
            anchors.centerIn: parent
            spacing: 24

            Repeater {
                model: ["salida", "entrada", "apps"]

                Item {
                    id: segment

                    required property string modelData
                    required property int index
                    readonly property bool selected: root.tab === index

                    width: label.width
                    height: 38

                    MonoText {
                        id: label

                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData
                        color: segment.selected ? "#7aa2f7" : segmentHover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
                    }

                    Rectangle {
                        visible: segment.selected
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 26
                        width: label.width
                        height: 2
                        color: "#7aa2f7"
                    }

                    HoverHandler {
                        id: segmentHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler { onTapped: root.tab = segment.index }
                }
            }
        }
    }

    Sep {}

    Column {
        width: parent.width
        visible: root.tab < 2

        Item {
            width: parent.width
            height: 96

            MonoText {
                x: 18
                y: 14
                width: parent.width - 36
                text: Audio.name(root.node)
                elide: Text.ElideRight
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
            }

            MonoText {
                x: 18
                y: 34
                text: Math.round(root.volume * 100)
                color: root.muted ? Qt.rgba(1, 1, 1, 0.45) : "#7aa2f7"
                font.pixelSize: 28
                font.bold: true
            }

            MonoText {
                id: unit

                x: 18 + 28 * 0.6 * String(Math.round(root.volume * 100)).length + 6
                y: 48
                text: "%"
                color: Qt.rgba(1, 1, 1, 0.45)
            }

            VolumeSlider {
                x: 18
                y: 72
                width: parent.width - 36
                value: root.volume
                muted: root.muted
                onMoved: v => Audio.setVolume(root.node, v)
            }
        }

        Sep {}

        Heading { text: "dispositivos" }

        Repeater {
            model: root.input ? Audio.sources : Audio.sinks

            DeviceRow {
                required property var modelData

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

        Item { width: 1; height: 8 }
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

                width: root.width - 2

                MonoText {
                    leftPadding: 18
                    width: parent.width
                    text: Audio.label(app.modelData)
                    elide: Text.ElideRight
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 11
                }

                VolumeRow { node: app.modelData }
            }
        }

        MonoText {
            visible: Audio.streams.length === 0
            leftPadding: 18
            topPadding: 6
            bottomPadding: 14
            text: "nada está sonando"
            color: Qt.rgba(1, 1, 1, 0.45)
        }

        Item { width: 1; height: 4 }
    }
}
