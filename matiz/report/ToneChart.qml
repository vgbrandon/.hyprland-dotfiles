import QtQuick

// Claridad frente a croma de cada papel: se ve que lo grande es apagado y lo pequeño, vivo.
Item {
    id: root

    readonly property real topChroma: 0.2
    readonly property var labelled: ["background", "border", "text_faint", "text", "accent", "secondary", "tertiary"]
    // Altura de cada etiqueta: sube hasta no pisar a las demás.
    readonly property var lift: {
        const placed = [];
        const result = {};
        for (const tone of (Report.data ? Report.data.tones : []).filter(t => labelled.includes(t.role))) {
            const half = Report.names[tone.role].length * 3.5 + 4;
            const x = 44 + (width - 44) * tone.l;
            let y = 280 * (1 - Math.min(tone.c, topChroma) / topChroma) - 29;
            while (placed.some(other => Math.abs(other.x - x) < other.half + half && Math.abs(other.y - y) < 14))
                y -= 2;
            placed.push({ x, y, half });
            result[tone.role] = y;
        }
        return result;
    }

    implicitHeight: 330

    Repeater {
        model: [0, 0.05, 0.1, 0.15, 0.2]

        Item {
            required property real modelData

            y: 280 * (1 - modelData / root.topChroma)
            width: root.width

            Rectangle {
                x: 44
                width: root.width - 44
                height: 1
                color: Qt.alpha(Report.border, 0.6)
            }
            Label {
                y: -7
                text: Report.number(parent.modelData, 2)
                color: Report.dim
                font.pixelSize: 11
                lineHeight: 1
            }
        }
    }

    Repeater {
        model: Report.data ? Report.data.tones : []

        Rectangle {
            id: dot

            required property var modelData

            readonly property bool named: root.labelled.includes(modelData.role) || area.containsMouse

            x: 44 + (root.width - 44) * modelData.l - width / 2
            y: 280 * (1 - Math.min(modelData.c, root.topChroma) / root.topChroma) - height / 2
            z: area.containsMouse ? 1 : 0
            width: 18
            height: 18
            radius: 9
            color: modelData.color
            border.width: 1
            border.color: Qt.alpha(Report.text, 0.35)

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: area.containsMouse || !(dot.modelData.role in root.lift) ? -20 : root.lift[dot.modelData.role] - dot.y
                text: Report.names[dot.modelData.role] + (area.containsMouse ? ` · claridad ${Report.number(dot.modelData.l, 2)} · croma ${Report.number(dot.modelData.c, 3)}` : "")
                font.pixelSize: 11
                lineHeight: 1
                wrapMode: Text.NoWrap
                visible: dot.named
            }
            MouseArea {
                id: area

                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }
        }
    }

    Repeater {
        model: [0, 0.25, 0.5, 0.75, 1]

        Label {
            required property real modelData

            x: 44 + (root.width - 44) * modelData - (modelData === 1 ? width : modelData === 0 ? 0 : width / 2)
            y: 290
            text: modelData === 0 ? "0 (negro)" : modelData === 1 ? "1 (blanco)" : Report.number(modelData, 2)
            color: Report.dim
            font.pixelSize: 11
        }
    }
    Label {
        x: 44 + (root.width - 44 - width) / 2
        y: 312
        text: "claridad"
        color: Report.dim
        font.pixelSize: 11
    }
    Label {
        x: 50
        y: 6
        text: "croma (viveza)"
        color: Report.dim
        font.pixelSize: 11
    }
}
