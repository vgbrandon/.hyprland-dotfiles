import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services

// La imagen congelada es un PPM de la pantalla: el color se lee de ahí, así la lupa nunca se ve a sí misma.
Item {
    id: root

    required property string source

    signal closeRequested

    readonly property int cells: 9
    readonly property int cellSize: 16
    readonly property int loupe: cells * cellSize

    property point mouse: Qt.point(width / 2, height / 2)
    property string hex: "#000000"
    readonly property real scaleX: image.sourceSize.width / Math.max(1, width)
    readonly property real scaleY: image.sourceSize.height / Math.max(1, height)
    readonly property int px: Math.max(0, Math.min(image.sourceSize.width - 1, Math.floor(mouse.x * scaleX)))
    readonly property int py: Math.max(0, Math.min(image.sourceSize.height - 1, Math.floor(mouse.y * scaleY)))

    function pick() {
        Quickshell.execDetached(["sh", "-c", `printf '%s' "${hex}" | wl-copy; notify-send -i "color:${hex}" "Color copiado" "${hex}"`]);
        closeRequested();
    }

    function read() {
        if (image.status !== Image.Ready)
            return;
        const header = ("P6\n" + image.sourceSize.width + " " + image.sourceSize.height + "\n255\n").length;
        const offset = header + (py * image.sourceSize.width + px) * 3;
        reader.command = ["od", "-An", "-tx1", "-j", String(offset), "-N", "3", root.source];
        reader.running = true;
    }

    focus: true
    Component.onCompleted: forceActiveFocus()

    Shortcut {
        sequence: "Escape"
        onActivated: root.closeRequested()
    }

    Keys.onEscapePressed: closeRequested()

    Process {
        id: reader

        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split(/\s+/);
                if (v.length === 3)
                    root.hex = "#" + v.join("").toUpperCase();
            }
        }
    }

    Timer {
        id: throttle

        interval: 30
        onTriggered: root.read()
    }

    Image {
        id: image

        anchors.fill: parent
        source: "file://" + root.source
        cache: false
        smooth: false
    }

    // Un velo apenas perceptible indica que la pantalla está congelada.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.12)
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: mouse => {
            root.mouse = Qt.point(mouse.x, mouse.y);
            throttle.restart();
        }
        onPressed: mouse => mouse.button === Qt.RightButton ? root.closeRequested() : root.pick()
    }

    Item {
        id: card

        readonly property int gap: 22
        readonly property int margin: 10
        readonly property bool flipX: root.mouse.x + gap + width > root.width
        readonly property bool flipY: root.mouse.y + gap + height > root.height

        x: Math.round(flipX ? root.mouse.x - gap - width : root.mouse.x + gap)
        y: Math.round(flipY ? root.mouse.y - gap - height : root.mouse.y + gap)
        width: root.loupe + 24 + 2 + margin * 2
        height: frame.height + margin * 2

        Rectangle {
            anchors.fill: parent
            radius: HyprGaps.rounding
            color: "#1a1b26"
        }

        // Recorta el bloque de color a las esquinas redondeadas del marco.
        ClippingRectangle {
            id: frame

            x: card.margin
            y: card.margin
            width: parent.width - card.margin * 2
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
                    height: root.loupe + 24

                    // Lupa cuadrada de 9x9 píxeles ampliados.
                    Item {
                        id: zoom

                        x: Math.round((parent.width - width) / 2)
                        y: 12
                        width: root.loupe
                        height: root.loupe

                        ShaderEffectSource {
                            anchors.fill: parent
                            sourceItem: image
                            sourceRect: Qt.rect(root.mouse.x - Math.floor(root.cells / 2), root.mouse.y - Math.floor(root.cells / 2), root.cells, root.cells)
                            smooth: false
                            live: true
                        }

                        // Rejilla tenue entre píxeles.
                        Repeater {
                            model: root.cells - 1

                            Rectangle {
                                required property int index

                                x: (index + 1) * root.cellSize
                                width: 1
                                height: parent.height
                                color: Qt.rgba(0, 0, 0, 0.18)
                            }
                        }

                        Repeater {
                            model: root.cells - 1

                            Rectangle {
                                required property int index

                                y: (index + 1) * root.cellSize
                                width: parent.width
                                height: 1
                                color: Qt.rgba(0, 0, 0, 0.18)
                            }
                        }

                        // El píxel elegido, con doble contorno para que se vea sobre cualquier color.
                        Rectangle {
                            anchors.centerIn: parent
                            width: root.cellSize
                            height: root.cellSize
                            color: "transparent"
                            border.width: 2
                            border.color: "#000000"

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                color: "transparent"
                                border.width: 1
                                border.color: "#ffffff"
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                Row {
                    width: parent.width
                    height: 46

                    Item {
                        width: 46
                        height: 46

                        // Se extiende bajo el borde: el recorte deja 1 px sin cubrir a la izquierda.
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: -1
                            color: root.hex
                        }
                    }

                    Rectangle {
                        width: 1
                        height: 46
                        color: Qt.rgba(1, 1, 1, 0.12)
                    }

                    Item {
                        width: parent.width - 47
                        height: 46

                        Text {
                            anchors.centerIn: parent
                            text: root.hex
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            font.bold: true
                        }
                    }
                }
            }
        }
    }
}
