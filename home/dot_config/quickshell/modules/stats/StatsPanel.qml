import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    panelWidth: 420

    function gib(bytes) {
        const g = bytes / 1073741824;
        return g.toFixed(g >= 10 ? 0 : 1) + " G";
    }

    function rate(bytes) {
        if (bytes >= 1048576)
            return (bytes / 1048576).toFixed(1) + " MB/s";
        if (bytes >= 1024)
            return Math.round(bytes / 1024) + " KB/s";
        return Math.round(bytes) + " B/s";
    }

    function span(seconds) {
        const d = Math.floor(seconds / 86400);
        const h = Math.floor(seconds % 86400 / 3600);
        const m = Math.floor(seconds % 3600 / 60);
        return d > 0 ? `${d}d ${h}h` : h > 0 ? `${h}h ${m}m` : `${m}m`;
    }

    // Del azul al amarillo y al rojo según la carga.
    function tint(v) {
        return v > 0.9 ? "#f7768e" : v > 0.7 ? "#e0af68" : "#7aa2f7";
    }

    // Título de sección: nombre a la izquierda, cifra principal a la derecha y un detalle debajo.
    component Head: Item {
        id: head

        property string label
        property string value
        property color valueColor: "#ffffff"
        property string detail

        width: parent ? parent.width : 0
        height: 44

        MonoText {
            x: 18
            y: 12
            text: head.label
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }

        MonoText {
            x: 18
            y: 24
            text: head.detail
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 11
        }

        MonoText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            y: 10
            text: head.value
            color: head.valueColor
            font.pixelSize: 20
            font.bold: true
        }
    }

    component Chart: Item {
        property alias graph: g

        width: parent ? parent.width : 0
        height: 52

        Graph {
            id: g

            x: 18
            width: parent.width - 36
            height: parent.height
        }
    }

    component Bar: Item {
        id: bar

        property string label
        property real value: 0
        property string text

        width: parent ? parent.width : 0
        height: 28

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: bar.label
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 11
        }

        Rectangle {
            x: 62
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 62 - 118
            height: 4
            radius: 2
            color: Qt.rgba(1, 1, 1, 0.08)

            Rectangle {
                width: parent.width * Math.max(0, Math.min(bar.value, 1))
                height: parent.height
                radius: 2
                color: root.tint(bar.value)

                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            }
        }

        MonoText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            width: 96
            horizontalAlignment: Text.AlignRight
            text: bar.text
            font.pixelSize: 11
        }
    }

    PanelHead {
        title: "sistema"
        side: "activo " + root.span(Stats.uptime)
    }

    Sep {}

    Column {
        width: parent.width
        bottomPadding: 8

        Head {
            label: "CPU"
            value: Math.round(Stats.cpu * 100) + "%"
            valueColor: root.tint(Stats.cpu)
            detail: (Stats.cpuTemp > 0 ? Math.round(Stats.cpuTemp) + "° · " : "") + (Stats.cpuMhz / 1000).toFixed(1) + " GHz · carga " + Stats.loads.map(l => l.toFixed(1)).join(" ")
        }

        Chart {
            graph.values: Stats.cpuHistory
            graph.max: 1
            graph.color: root.tint(Stats.cpu)
        }

        // Un trazo por núcleo.
        Row {
            x: 18
            width: parent.width - 36
            height: 26
            topPadding: 10
            spacing: 2

            Repeater {
                model: Stats.cores

                Item {
                    id: core

                    required property real modelData

                    width: (parent.width - (Stats.cores.length - 1) * 2) / Math.max(1, Stats.cores.length)
                    height: 16

                    Rectangle {
                        anchors.fill: parent
                        radius: 1
                        color: Qt.rgba(1, 1, 1, 0.08)
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(1, parent.height * core.modelData)
                        radius: 1
                        color: root.tint(core.modelData)

                        Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    Sep {}

    Column {
        width: parent.width
        bottomPadding: 8

        Head {
            label: "MEMORIA"
            value: Math.round(Stats.memTotal > 0 ? Stats.memUsed / Stats.memTotal * 100 : 0) + "%"
            valueColor: root.tint(Stats.memTotal > 0 ? Stats.memUsed / Stats.memTotal : 0)
            detail: root.gib(Stats.memUsed) + " de " + root.gib(Stats.memTotal) + " · caché " + root.gib(Stats.memCached)
        }

        Chart {
            graph.values: Stats.memHistory
            graph.max: 1
            graph.color: "#bb9af7"
        }

        Bar {
            visible: Stats.swapTotal > 0
            height: visible ? 28 : 0
            label: "swap"
            value: Stats.swapTotal > 0 ? Stats.swapUsed / Stats.swapTotal : 0
            text: root.gib(Stats.swapUsed) + " / " + root.gib(Stats.swapTotal)
        }

        Bar {
            label: "disco"
            value: Stats.diskTotal > 0 ? Stats.diskUsed / Stats.diskTotal : 0
            text: root.gib(Stats.diskUsed) + " / " + root.gib(Stats.diskTotal)
        }
    }

    Sep { visible: Stats.hasGpu }

    Column {
        visible: Stats.hasGpu
        width: parent.width
        bottomPadding: 8

        Head {
            label: "GPU"
            value: Math.round(Stats.gpu * 100) + "%"
            valueColor: root.tint(Stats.gpu)
            detail: (Stats.gpuTemp > 0 ? Math.round(Stats.gpuTemp) + "° · " : "") + "vram " + root.gib(Stats.vramUsed) + " de " + root.gib(Stats.vramTotal)
        }

        Chart {
            graph.values: Stats.gpuHistory
            graph.max: 1
            graph.color: "#9ece6a"
        }
    }

    Sep {}

    Column {
        width: parent.width
        bottomPadding: 8

        Head {
            label: "RED"
            value: "↓ " + root.rate(Stats.netDown)
            detail: "↑ " + root.rate(Stats.netUp)
        }

        Chart {
            // Descarga y subida comparten escala para poder compararlas.
            readonly property real peak: Math.max(1, ...Stats.netDownHistory, ...Stats.netUpHistory) * 1.15

            graph.values: Stats.netDownHistory
            graph.max: peak
            graph.color: "#7dcfff"

            Graph {
                x: 18
                width: parent.width - 36
                height: parent.height
                values: Stats.netUpHistory
                max: parent.peak
                color: "#e0af68"
            }
        }
    }

    Sep { visible: Stats.procs.length > 0 }

    Column {
        visible: Stats.procs.length > 0
        width: parent.width
        topPadding: 10
        bottomPadding: 10

        MonoText {
            x: 18
            bottomPadding: 6
            text: "PROCESOS"
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }

        Repeater {
            model: Stats.procs

            Item {
                id: proc

                required property var modelData

                width: parent.width
                height: 24

                MonoText {
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 150
                    text: proc.modelData.name
                    elide: Text.ElideRight
                }

                MonoText {
                    anchors.right: parent.right
                    anchors.rightMargin: 78
                    anchors.verticalCenter: parent.verticalCenter
                    text: proc.modelData.cpu.toFixed(0) + "%"
                    color: root.tint(proc.modelData.cpu / 100)
                }

                MonoText {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: 50
                    horizontalAlignment: Text.AlignRight
                    text: proc.modelData.mem.toFixed(1) + "% ram"
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 10
                }
            }
        }
    }
}
