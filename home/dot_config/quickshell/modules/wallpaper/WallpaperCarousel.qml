import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    signal closeRequested

    readonly property string folder: Quickshell.env("HOME") + "/Pictures/wallpapers"
    readonly property string thumbDir: Quickshell.cachePath("wallpapers-1280")
    // Sube al terminar de generar las miniaturas; hasta entonces se usan los originales.
    property int thumbsVersion: 0
    // Miniaturas proporcionales a la pantalla.
    readonly property int cellWidth: Math.min(width * 0.32, 560)
    readonly property int cellHeight: cellWidth * 9 / 16

    function reset() {
        keys.forceActiveFocus();
        query.running = true;
        thumbs.running = true;
    }

    // Salta sin animar a la imagen que ya está de fondo en este monitor.
    function selectCurrent(output) {
        const monitor = Hyprland.focusedMonitor?.name;
        const line = output.split("\n").find(l => l.includes(": " + monitor + ":") && l.includes("image: "));
        const path = line ? line.slice(line.indexOf("image: ") + 7).trim() : "";
        const index = path ? files.indexOf("file://" + path) : -1;
        list.highlightMoveDuration = 0;
        list.currentIndex = Math.max(0, index);
        Qt.callLater(() => list.highlightMoveDuration = 220);
    }

    // Miniaturas en disco: decodificar originales de 4K en cada apertura es lo que hacía lenta la carga.
    Process {
        id: thumbs

        running: true
        command: ["sh", "-c", `mkdir -p "$DST"
find "$SRC" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) -print0 |
xargs -0 -n1 -P4 sh -c 'o="$DST/$(basename "$1").jpg"; [ -s "$o" ] && [ "$o" -nt "$1" ] || nice ffmpeg -v error -y -i "$1" -frames:v 1 -vf scale=1280:-2 -q:v 2 "$o"' _`]
        environment: ({ SRC: root.folder, DST: root.thumbDir })
        onExited: root.thumbsVersion++
    }

    Process {
        id: query

        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: root.selectCurrent(text)
        }
    }

    // Sin "simple" ni "none": ignoran la duración y se verían distintos al resto.
    readonly property var transitions: ["fade", "left", "right", "top", "bottom", "wipe", "wave", "grow", "center", "any", "outer"]

    function apply(path) {
        const type = transitions[Math.floor(Math.random() * transitions.length)];
        Quickshell.execDetached(["awww", "img", path, "--transition-type", type, "--transition-duration", "2", "--transition-fps", "60"]);
        closeRequested();
    }

    function step(delta) {
        list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + delta));
    }

    color: Qt.rgba(0.06, 0.06, 0.1, 0.88)

    // Un clic en el fondo cierra.
    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    FolderListModel {
        id: files

        folder: "file://" + root.folder
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    Item {
        id: keys

        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if ([Qt.Key_Right, Qt.Key_Tab, Qt.Key_Down, Qt.Key_L, Qt.Key_J].includes(event.key)) {
                root.step(1);
            } else if ([Qt.Key_Left, Qt.Key_Backtab, Qt.Key_Up, Qt.Key_H, Qt.Key_K].includes(event.key)) {
                root.step(-1);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (list.count > 0)
                    root.apply(files.get(list.currentIndex, "filePath"));
            } else if (event.key === Qt.Key_Escape) {
                root.closeRequested();
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    ListView {
        id: list

        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -20
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.cellHeight * 1.4
        orientation: ListView.Horizontal
        clip: true
        spacing: 0
        model: files
        // Margen para poder centrar también la primera y la última.
        leftMargin: (width - root.cellWidth) / 2
        rightMargin: leftMargin
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - root.cellWidth) / 2
        preferredHighlightEnd: preferredHighlightBegin + root.cellWidth
        highlightMoveDuration: 220
        boundsBehavior: Flickable.StopAtBounds

        WheelHandler {
            onWheel: event => root.step(event.angleDelta.y > 0 || event.angleDelta.x > 0 ? -1 : 1)
        }

        delegate: Item {
            id: cell

            required property int index
            required property string filePath
            required property string fileName
            readonly property bool selected: index === list.currentIndex

            width: root.cellWidth
            height: list.height

            // Se anima el tamaño real, no `scale`: escalar la textura ya dibujada es lo que emborronaba.
            ClippingRectangle {
                anchors.centerIn: parent
                width: (root.cellWidth - 24) * (cell.selected ? 1.12 : 0.92)
                height: (root.cellHeight - 24) * (cell.selected ? 1.12 : 0.92)
                radius: Math.max(0, HyprGaps.rounding)
                color: Qt.rgba(1, 1, 1, 0.05)
                border.width: 1
                border.color: cell.selected ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

                Behavior on border.color { ColorAnimation { duration: 160 } }

                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Image {
                    id: image

                    property bool thumbFailed: false
                    readonly property string original: "file://" + cell.filePath

                    anchors.fill: parent
                    source: root.thumbsVersion > 0 && !thumbFailed ? "file://" + root.thumbDir + "/" + cell.fileName + ".jpg" : original
                    sourceSize: Qt.size(1280, 720)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    onStatusChanged: if (status === Image.Error && source !== original) thumbFailed = true
                }

                // Se atenúa con una capa oscura: bajar la opacidad dejaba ver el escritorio a través de la imagen.
                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0.04, 0.04, 0.07, cell.selected ? 0 : 0.5)

                    Behavior on color { ColorAnimation { duration: 160 } }
                }
            }

            TapHandler {
                onTapped: cell.selected ? root.apply(cell.filePath) : list.currentIndex = cell.index
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: list.bottom
        anchors.topMargin: 8
        spacing: 14

        Text {
            text: list.count > 0 ? (files.get(list.currentIndex, "fileBaseName") ?? "") : "No hay imágenes en ~/Pictures/wallpapers"
            color: Qt.rgba(1, 1, 1, list.count > 0 ? 0.65 : 0.4)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
        }

        Text {
            visible: list.count > 0
            text: (list.currentIndex + 1) + " / " + list.count
            color: "#7aa2f7"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
        }
    }

    Rectangle {
        id: bar

        readonly property var segments: [
            { label: "←  →   Navegar", width: 130 },
            { label: "Enter   Aplicar", width: 124 },
            { label: "Esc   Cerrar", width: 116 }
        ]

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 48
        width: 130 + 124 + 116 + 2 + 22
        height: 44 + 20
        radius: HyprGaps.rounding
        color: "#1a1b26"

        // Absorbe el clic en los huecos para que no cierre el selector.
        MouseArea {
            anchors.fill: parent
        }

        ClippingRectangle {
            x: 10
            y: 10
            width: parent.width - 20
            height: 44
            radius: 10
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)

            Row {
                x: 1
                y: 1

                Repeater {
                    model: bar.segments

                    Row {
                        id: segment

                        required property var modelData
                        required property int index

                        Item {
                            width: segment.modelData.width
                            height: 42

                            Rectangle {
                                anchors.fill: parent
                                color: Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered && segment.index > 0 ? 0.05 : 0)
                            }

                            Text {
                                anchors.centerIn: parent
                                text: segment.modelData.label
                                color: Qt.rgba(1, 1, 1, 0.7)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }

                            HoverHandler {
                                id: hover
                                cursorShape: segment.index > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            }

                            TapHandler {
                                id: tap
                                onTapped: {
                                    if (segment.index === 1 && list.count > 0)
                                        root.apply(files.get(list.currentIndex, "filePath"));
                                    else if (segment.index === 2)
                                        root.closeRequested();
                                }
                            }
                        }

                        Rectangle {
                            visible: segment.index < bar.segments.length - 1
                            width: 1
                            height: 42
                            color: Qt.rgba(1, 1, 1, 0.07)
                        }
                    }
                }
            }
        }
    }
}
