import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.components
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
    // El monitor con la barra: su lado no cuenta como marco.
    property bool hasBar: false
    readonly property real holeL: hasBar && Settings.shownSide === "left" ? Settings.barHeight : Settings.frame
    readonly property real holeT: hasBar && Settings.shownSide === "top" ? Settings.barHeight : Settings.frame
    readonly property real holeR: hasBar && Settings.shownSide === "right" ? Settings.barHeight : Settings.frame
    readonly property real holeB: hasBar && Settings.shownSide === "bottom" ? Settings.barHeight : Settings.frame

    readonly property var modes: [
        { id: "region", key: "r", label: "Región", glyph: "" },
        { id: "window", key: "v", label: "Ventana", glyph: "" },
        { id: "screen", key: "p", label: "Pantalla", glyph: "" }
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
        // La inicial de cada opción es su atajo (por letra, no por tecla física).
        const key = event.text.toLowerCase();
        const picked = modes.find(m => m.key === key);
        if (picked)
            setMode(picked.id);
        else if (recording && key === "a")
            audioToggled();
        else if (mode === "screen" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter))
            finish(Qt.rect(0, 0, width, height));
    }

    Image {
        anchors.fill: parent
        source: "file://" + root.source
        cache: false
    }

    // Cuatro paneles oscuros alrededor de la selección, que queda a brillo normal. Solo dentro del hueco:
    // el marco y la barra no se atenúan para que el panel de modos se funda con ellos.
    Item {
        id: holeMask

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            x: root.holeL
            y: root.holeT
            width: root.width - root.holeL - root.holeR
            height: root.height - root.holeT - root.holeB
            radius: HyprGaps.rounding + HyprGaps.top - Settings.frame
        }
    }

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: holeMask
        }

        Rectangle { x: 0; y: 0; width: root.width; height: root.selection.y; color: root.dim }
        Rectangle { x: 0; y: root.selection.y + root.selection.height; width: root.width; height: root.height - y; color: root.dim }
        Rectangle { x: 0; y: root.selection.y; width: root.selection.x; height: root.selection.height; color: root.dim }
        Rectangle { x: root.selection.x + root.selection.width; y: root.selection.y; width: root.width - x; height: root.selection.height; color: root.dim }
    }

    Rectangle {
        visible: root.selection.width > 0
        x: root.selection.x
        y: root.selection.y
        width: root.selection.width
        height: root.selection.height
        color: "transparent"
        border.width: 2
        border.color: root.recording ? Theme.red : Theme.accent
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
        color: Theme.background
        border.width: 1
        border.color: Theme.fg(0.14)

        Text {
            id: size

            anchors.centerIn: parent
            text: Math.round(root.dragRect.width) + " × " + Math.round(root.dragRect.height)
            color: Theme.text
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
        }
    }

    FrameInfo {
        id: ring

        side: root.hasBar ? Settings.shownSide : ""
    }

    FrameSlot {
        id: toolbar

        info: ring
        modal: false
        progress: 1

        // Un segmento más (Audio) cuando se graba.
        readonly property int count: root.modes.length + (root.recording ? 1 : 0)

        // Pegado abajo, o arriba si la barra ocupa el borde de abajo.
        side: root.hasBar && Settings.shownSide === "bottom" ? "top" : "bottom"
        visible: root.showToolbar && !root.dragActive
        contentWidth: cells.width + 16
        contentHeight: 36 + 16

        // Absorbe el ratón para que no llegue a la selección de detrás.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
        }

        Row {
            id: cells

            x: 8
            y: 8
            height: 36

            Repeater {
                model: toolbar.count

                Item {
                    id: item

                    required property int index
                    readonly property bool audio: index === root.modes.length
                    readonly property var info: audio ? null : root.modes[index]
                    readonly property bool current: audio ? root.withAudio : root.mode === info.id
                    readonly property color tint: audio ? Theme.red : Theme.accent

                    width: group.width + 32
                    height: parent.height

                    // Icono y texto al costado; la opción elegida colorea su icono y la inicial es el atajo.
                    Row {
                        id: group

                        anchors.centerIn: parent
                        spacing: 8

                        MonoText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: item.audio ? (root.withAudio ? "\uf028" : "\uf026") : item.info.glyph
                            color: item.current ? item.tint : Theme.text
                            font.pixelSize: 14
                        }

                        MonoText {
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.StyledText
                            text: {
                                const label = (item.audio ? "audio" : item.info.label).toLowerCase();
                                return "<font color='" + Theme.accent + "'>" + label.charAt(0) + "</font>" + label.slice(1);
                            }
                            color: item.current || hover.hovered ? Theme.text : Theme.fg(0.45)
                        }
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: item.audio ? root.audioToggled() : root.setMode(item.info.id)
                    }
                }
            }
        }
    }
}
