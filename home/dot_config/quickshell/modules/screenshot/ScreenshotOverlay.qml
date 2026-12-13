import QtQuick
import Quickshell.Widgets
import qs.services

// Pantalla congelada con atenuado; el modo activo decide qué se elige con el ratón.
Item {
    id: root

    required property string source
    required property var windows
    required property point origin

    signal closeRequested
    signal captured(string geometry)
    signal modeRequested(string id)
    signal dragStarted(point global)
    signal dragMoved(point global)
    signal dragFinished
    signal pointerEntered
    signal audioToggled

    property bool recording: false
    property bool withAudio: false

    // El arrastre de región es global: puede cruzar de un monitor a otro.
    property bool dragActive: false
    property rect dragRect: Qt.rect(0, 0, 0, 0)
    property point dragCursor: Qt.point(-1, -1)
    property bool showToolbar: true

    readonly property var modes: [
        { id: "region", label: "Región", glyph: "" },
        { id: "window", label: "Ventana", glyph: "" },
        { id: "screen", label: "Pantalla", glyph: "" }
    ]
    readonly property color dim: Qt.rgba(0, 0, 0, 0.45)
    required property string mode

    property point mouse: Qt.point(-1, -1)

    readonly property rect selection: {
        if (mode === "region" && dragActive) {
            const x0 = Math.max(0, dragRect.x - origin.x), y0 = Math.max(0, dragRect.y - origin.y);
            const x1 = Math.min(width, dragRect.x + dragRect.width - origin.x), y1 = Math.min(height, dragRect.y + dragRect.height - origin.y);
            return x1 > x0 && y1 > y0 ? Qt.rect(x0, y0, x1 - x0, y1 - y0) : Qt.rect(0, 0, 0, 0);
        }
        if (mode === "window" && hovered && area.containsMouse)
            return Qt.rect(hovered.at[0] - origin.x, hovered.at[1] - origin.y, hovered.size[0], hovered.size[1]);
        if (mode === "screen" && area.containsMouse)
            return Qt.rect(0, 0, width, height);
        return Qt.rect(0, 0, 0, 0);
    }
    readonly property var hovered: {
        for (const w of windows) {
            const x = w.at[0] - origin.x, y = w.at[1] - origin.y;
            if (mouse.x >= x && mouse.x < x + w.size[0] && mouse.y >= y && mouse.y < y + w.size[1])
                return w;
        }
        return null;
    }

    function setMode(id) {
        modeRequested(id);
    }

    function finish(r) {
        if (r.width < 2 || r.height < 2)
            return;
        captured(`${Math.round(r.x + origin.x)},${Math.round(r.y + origin.y)} ${Math.round(r.width)}x${Math.round(r.height)}`);
    }

    focus: true
    Component.onCompleted: forceActiveFocus()

    Shortcut {
        sequence: "Escape"
        onActivated: root.closeRequested()
    }

    Keys.onEscapePressed: closeRequested()
    Keys.onTabPressed: setMode(modes[(modes.findIndex(m => m.id === mode) + 1) % modes.length].id)
    Keys.onPressed: event => {
        if (recording && event.key === Qt.Key_A)
            return audioToggled();
        const i = parseInt(event.text) - 1;
        if (i >= 0 && i < modes.length)
            setMode(modes[i].id);
        else if (mode === "screen" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter))
            finish(Qt.rect(0, 0, width, height));
    }

    Image {
        anchors.fill: parent
        source: "file://" + root.source
        cache: false
    }

    // Cuatro paneles oscuros alrededor de la selección, que queda a brillo normal.
    Rectangle { x: 0; y: 0; width: root.width; height: root.selection.y; color: root.dim }
    Rectangle { x: 0; y: root.selection.y + root.selection.height; width: root.width; height: root.height - y; color: root.dim }
    Rectangle { x: 0; y: root.selection.y; width: root.selection.x; height: root.selection.height; color: root.dim }
    Rectangle { x: root.selection.x + root.selection.width; y: root.selection.y; width: root.width - x; height: root.selection.height; color: root.dim }

    Rectangle {
        visible: root.selection.width > 0
        x: root.selection.x
        y: root.selection.y
        width: root.selection.width
        height: root.selection.height
        color: "transparent"
        border.width: 2
        border.color: root.recording ? "#f7768e" : "#7aa2f7"
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: root.pointerEntered()
        onPositionChanged: m => {
            root.mouse = Qt.point(m.x, m.y);
            if (pressed && root.mode === "region")
                root.dragMoved(Qt.point(m.x + root.origin.x, m.y + root.origin.y));
        }
        onPressed: m => {
            if (m.button === Qt.RightButton)
                return root.closeRequested();
            root.mouse = Qt.point(m.x, m.y);
            if (root.mode === "region")
                root.dragStarted(Qt.point(m.x + root.origin.x, m.y + root.origin.y));
        }
        onReleased: m => {
            if (m.button !== Qt.LeftButton)
                return;
            if (root.mode === "region")
                root.dragFinished();
            else
                root.finish(root.selection);
        }
    }

    // Medidas de la región, junto al cursor, en el monitor donde esté.
    Rectangle {
        readonly property point local: Qt.point(root.dragCursor.x - root.origin.x, root.dragCursor.y - root.origin.y)

        visible: root.dragActive && local.x >= 0 && local.x < root.width && local.y >= 0 && local.y < root.height
        x: Math.min(root.width - width, local.x + 14)
        y: Math.min(root.height - height, local.y + 14)
        width: size.implicitWidth + 16
        height: 26
        radius: 8
        color: "#1a1b26"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Text {
            id: size

            anchors.centerIn: parent
            text: Math.round(root.dragRect.width) + " × " + Math.round(root.dragRect.height)
            color: "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
        }
    }

    Rectangle {
        id: toolbar

        // Un segmento más (Audio) cuando se graba.
        readonly property int count: root.modes.length + (root.recording ? 1 : 0)

        visible: root.showToolbar && !root.dragActive
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        width: 362
        height: frame.height + 20
        radius: HyprGaps.rounding
        color: "#1a1b26"

        // Absorbe el ratón para que no llegue a la selección de detrás.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
        }

        ClippingRectangle {
            id: frame

            x: 10
            y: 10
            width: parent.width - 20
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
                    height: 30

                    Text {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.mode === "region" ? (root.recording ? "Arrastra para grabar un área" : "Arrastra para elegir un área") : root.mode === "window" ? "Clic en una ventana" : (root.recording ? "Clic o Enter para grabar el monitor" : "Clic o Enter para capturar el monitor")
                        color: Qt.rgba(1, 1, 1, 0.65)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    Text {
                        x: parent.width - width - 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Esc"
                        color: Qt.rgba(1, 1, 1, 0.35)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                Row {
                    Repeater {
                        model: toolbar.count

                        Item {
                            id: item

                            required property int index
                            readonly property bool audio: index === root.modes.length
                            readonly property var info: audio ? null : root.modes[index]
                            readonly property bool current: audio ? root.withAudio : root.mode === info.id
                            readonly property color tint: audio ? "#f7768e" : "#7aa2f7"

                            width: column.width / toolbar.count
                            height: 48

                            // El relleno se extiende bajo el borde del marco: el recorte deja 1 px sin cubrir.
                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: item.index === 0 ? -1 : 0
                                anchors.rightMargin: item.index === toolbar.count - 1 ? -1 : 0
                                anchors.bottomMargin: -1
                                color: item.current ? (item.audio ? Qt.rgba(0.97, 0.46, 0.56, 0.15) : Qt.rgba(0.48, 0.64, 0.97, 0.15)) : hover.hovered ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                            }

                            Rectangle {
                                visible: item.index > 0
                                width: 1
                                height: parent.height
                                color: Qt.rgba(1, 1, 1, 0.07)
                            }

                            Text {
                                x: 8
                                y: parent.height - height - 5
                                text: item.audio ? "A" : item.index + 1
                                color: Qt.rgba(1, 1, 1, 0.35)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 3

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: item.audio ? (root.withAudio ? "\uf028" : "\uf026") : item.info.glyph
                                    color: item.current ? item.tint : "#ffffff"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: item.audio ? "Audio" : item.info.label
                                    color: item.current ? "#ffffff" : Qt.rgba(1, 1, 1, 0.6)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }
                            }

                            HoverHandler {
                                id: hover
                            }

                            TapHandler {
                                onTapped: item.audio ? root.audioToggled() : root.setMode(item.info.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
