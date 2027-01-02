import QtQuick

// Cuánto color de la imagen cae en cada grado de la rueda.
Item {
    id: root

    property string title: ""
    property var bins: []
    // Tonos señalados: { h, label }.
    property var marks: []

    readonly property real total: Math.max(1e-9, bins.reduce((sum, value) => sum + value, 0))
    // Barras de 4°: una por grado no se distingue.
    readonly property var bars: {
        const grouped = [];
        for (let i = 0; i < 360 && bins.length === 360; i += 4)
            grouped.push((bins[i] + bins[i + 1] + bins[i + 2] + bins[i + 3]) / total);
        return grouped;
    }
    readonly property real peak: Math.max(1e-9, ...bars)
    readonly property int hovered: mouse.containsMouse ? Math.min(89, Math.max(0, Math.floor(mouse.mouseX / width * 90))) : -1

    implicitHeight: 172

    Label {
        text: root.title
        lineHeight: 1
    }
    Label {
        anchors.right: parent.right
        text: root.hovered < 0 || root.bars.length === 0 ? "" : `${root.hovered * 4}°–${root.hovered * 4 + 4}°: ${Report.number(root.bars[root.hovered] * 100, 1)} %`
        lineHeight: 1
    }

    Repeater {
        model: root.marks

        Label {
            required property var modelData

            x: Math.max(0, Math.min(root.width - width, modelData.h / 360 * root.width - width / 2))
            y: 26
            text: modelData.label
            color: Report.dim
            font.pixelSize: 11
            lineHeight: 1

            Rectangle {
                x: parent.modelData.h / 360 * root.width - parent.x
                y: 17
                width: 1
                height: 100
                color: Qt.alpha(Report.text, 0.35)
            }
        }
    }

    Row {
        y: 44
        height: 100

        Repeater {
            model: root.bars

            Item {
                required property int index
                required property real modelData

                width: root.width / 90
                height: 100

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width - 2
                    height: parent.modelData > 0 ? Math.max(1, parent.modelData / root.peak * 100) : 0
                    topLeftRadius: 3
                    topRightRadius: 3
                    color: Report.data.wheel[parent.index * 4 + 2]
                    opacity: root.hovered < 0 || root.hovered === parent.index ? 1 : 0.5
                }
            }
        }
    }

    Rectangle {
        y: 144
        width: parent.width
        height: 1
        color: Report.border
    }

    Repeater {
        model: [0, 90, 180, 270, 360]

        Label {
            required property int modelData

            x: modelData / 360 * (root.width - width)
            y: 150
            text: modelData + "°"
            color: Report.dim
            font.pixelSize: 11
        }
    }

    MouseArea {
        id: mouse

        y: 44
        width: parent.width
        height: 100
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
