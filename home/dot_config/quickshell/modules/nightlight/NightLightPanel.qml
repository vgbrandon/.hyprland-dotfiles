import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    readonly property real fraction: (NightLight.temperature - NightLight.minTemp) / (NightLight.maxTemp - NightLight.minTemp)

    function describe(k) {
        if (k >= 5000)
            return "suave";
        if (k >= 3500)
            return "cálido";
        return "muy cálido";
    }

    // Flecha que mueve media hora; la hora se muestra entre dos de ellas.
    component Step: MonoText {
        id: step

        property int delta: 30

        signal stepped(int delta)

        color: hover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 14
        padding: 4

        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: step.stepped(step.delta) }
    }

    PanelHead {
        title: "luz nocturna"
        switchable: true
        checked: NightLight.manual
        onToggled: NightLight.setManual(!NightLight.manual)
    }

    Sep {}

    Item {
        width: parent.width
        height: 112

        MonoText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14
            text: NightLight.temperature + "k"
            font.pixelSize: 30
            font.bold: true
            color: NightLight.active ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
        }

        MonoText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 56
            text: root.describe(NightLight.temperature) + (NightLight.active && !NightLight.manual ? " · por horario" : "")
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 11
        }

        VolumeSlider {
            x: 18
            y: 80
            width: parent.width - 36
            value: root.fraction
            muted: !NightLight.active
            onMoved: v => NightLight.setTemperature(NightLight.minTemp + v * (NightLight.maxTemp - NightLight.minTemp))
        }
    }

    Sep {}

    Item {
        width: parent.width
        height: 44

        Row {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            opacity: NightLight.scheduled ? 1 : 0.4

            Step { text: "‹"; delta: -30; onStepped: d => NightLight.setWindow(NightLight.from + d, NightLight.to) }
            MonoText { anchors.verticalCenter: parent.verticalCenter; text: NightLight.clock(NightLight.from) }
            Step { text: "›"; onStepped: d => NightLight.setWindow(NightLight.from + d, NightLight.to) }

            MonoText { anchors.verticalCenter: parent.verticalCenter; text: "→"; color: Qt.rgba(1, 1, 1, 0.45) }

            Step { text: "‹"; delta: -30; onStepped: d => NightLight.setWindow(NightLight.from, NightLight.to + d) }
            MonoText { anchors.verticalCenter: parent.verticalCenter; text: NightLight.clock(NightLight.to) }
            Step { text: "›"; onStepped: d => NightLight.setWindow(NightLight.from, NightLight.to + d) }
        }

        TextSwitch {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            checked: NightLight.scheduled
            offText: "manual"
            onText: "horario"
            onToggled: NightLight.setScheduled(!NightLight.scheduled)
        }
    }
}
