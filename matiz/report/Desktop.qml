import QtQuick

// Maqueta del escritorio con la paleta puesta; no es una captura.
Rectangle {
    id: root

    readonly property var s: Report.scheme
    readonly property var ansi: s.ansi ?? []

    implicitHeight: width * 0.56
    color: Report.sunken
    radius: 12
    clip: true

    component Panel: Rectangle {
        color: Report.background
        radius: 12
    }

    Image {
        anchors.fill: parent
        source: Report.picture
        sourceSize.width: 1600
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Rectangle {
        id: bar

        anchors.right: parent.right
        width: 40
        height: parent.height
        color: Report.background

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14
            spacing: 8

            Repeater {
                model: 4

                Rectangle {
                    required property int index

                    width: 10
                    height: index === 0 ? 26 : 10
                    radius: 5
                    color: index === 0 ? Report.accent : Qt.alpha(Report.text, 0.25)
                }
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            text: "10\n42"
            font.bold: true
        }
    }

    Panel {
        x: 20
        y: 20
        width: 430
        height: editor.height + 44

        Code {
            id: editor

            x: 24
            y: 22
        }
    }

    Panel {
        anchors.right: bar.left
        anchors.bottom: parent.bottom
        anchors.margins: 20
        width: 330
        height: terminal.height + 36

        Column {
            id: terminal

            x: 20
            y: 18
            spacing: 8

            Label {
                textFormat: Text.RichText
                text: root.ansi.length ? `<font color="${root.ansi[4]}">~/matiz</font> <font color="${root.ansi[2]}">❯</font> cargo test` : ""
                lineHeight: 1
                wrapMode: Text.NoWrap
            }
            Label {
                textFormat: Text.RichText
                text: root.ansi.length ? `27 pruebas: <font color="${root.ansi[2]}">bien</font>, <font color="${root.ansi[3]}">1 aviso</font>, <font color="${root.ansi[1]}">0 errores</font>` : ""
                lineHeight: 1
                wrapMode: Text.NoWrap
            }
            Grid {
                columns: 8
                spacing: 6
                topPadding: 4

                Repeater {
                    model: root.ansi

                    Rectangle {
                        required property string modelData

                        width: 30
                        height: 16
                        radius: 4
                        color: modelData
                    }
                }
            }
        }
    }

    Panel {
        anchors.right: bar.left
        anchors.top: parent.top
        anchors.margins: 20
        width: 250
        height: notice.height + 32

        Column {
            id: notice

            x: 18
            y: 16
            width: parent.width - 36
            spacing: 10

            Label {
                text: "No se pudo conectar"
                color: root.s.red ?? Report.text
                lineHeight: 1
            }
            Label {
                width: parent.width
                text: "La red no responde."
                color: Report.dim
                lineHeight: 1
            }
            Rectangle {
                width: retry.width + 28
                height: 30
                radius: 8
                color: Report.accent

                Label {
                    id: retry

                    anchors.centerIn: parent
                    text: "Reintentar"
                    color: root.s.on_accent ?? Report.background
                    lineHeight: 1
                }
            }
        }
    }
}
