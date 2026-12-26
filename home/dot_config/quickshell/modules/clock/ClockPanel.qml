import QtQuick
import Quickshell.Io
import qs.components

PanelFrame {
    id: root

    property date now: new Date()
    property var times: ({})

    readonly property var zones: [
        { name: "méxico", tz: "America/Mexico_City" },
        { name: "argentina", tz: "America/Argentina/Buenos_Aires" },
        { name: "india", tz: "Asia/Kolkata" }
    ]

    function refresh() {
        now = new Date();
        if (!zoneReader.running)
            zoneReader.running = true;
    }

    // QML no convierte entre zonas horarias; date sí, y respeta el horario de verano.
    Process {
        id: zoneReader

        command: ["sh", "-c", "for tz; do TZ=$tz date +%H:%M; done", "sh"].concat(root.zones.map(z => z.tz))
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const map = {};
                root.zones.forEach((z, i) => map[z.tz] = lines[i] ?? "");
                root.times = map;
            }
        }
    }

    Item {
        width: parent.width
        height: 110

        MonoText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16
            text: Qt.formatTime(root.now, "HH:mm:ss")
            font.pixelSize: 36
            font.bold: true
        }

        MonoText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 68
            text: root.now.toLocaleDateString(Qt.locale("es"), "dddd d 'de' MMMM").toLowerCase()
            color: Qt.rgba(1, 1, 1, 0.45)
        }
    }

    Sep {}

    Repeater {
        model: root.zones

        Item {
            required property var modelData

            width: root.width
            height: 34

            MonoText {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                text: parent.modelData.name
                color: Qt.rgba(1, 1, 1, 0.45)
            }

            MonoText {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: root.times[parent.modelData.tz] ?? ""
            }
        }
    }
}
