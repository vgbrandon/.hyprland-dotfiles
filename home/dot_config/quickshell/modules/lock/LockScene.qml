import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

// Lo que se ve al bloquear: el fondo, el marco y, abajo, la contraseña y los botones de energía.
Item {
    id: root

    required property var lock
    required property string screenName
    // En la cortina previa al bloqueo, que además captura el escritorio para deslizarlo fuera.
    property bool capture: false
    property var output: null

    readonly property bool hasBar: screenName === Monitors.main
    // Los paneles van solo en la pantalla principal; si se desconecta con la sesión bloqueada, en las que queden.
    readonly property bool hasPanels: hasBar || !Quickshell.screens.some(s => s.name === Monitors.main)
    // Lo que mide la barra ahora: al bloquear ya está escondida y solo queda el aro.
    readonly property real barNow: Settings.frame + (Settings.barHeight - Settings.frame) * (1 - Settings.barHidden)
    readonly property real bar: barNow
    readonly property real holeL: hasBar && Settings.shownSide === "left" ? barNow : Settings.frame
    readonly property real holeT: hasBar && Settings.shownSide === "top" ? barNow : Settings.frame
    readonly property real holeR: hasBar && Settings.shownSide === "right" ? barNow : Settings.frame
    readonly property real holeB: hasBar && Settings.shownSide === "bottom" ? barNow : Settings.frame
    // Hasta que la captura llega no hay nada que enseñar: el fondo destaparía el escritorio de golpe.
    readonly property bool ready: !capture || shot.hasContent || lock.captureFailed || lock.slide >= 1

    opacity: lock.veil
    focus: true
    Component.onCompleted: forceActiveFocus()

    Keys.onPressed: event => {
        const text = event.text;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            lock.submit();
        else if (event.key === Qt.Key_Backspace)
            lock.password = lock.password.slice(0, -1);
        else if (event.key === Qt.Key_Escape || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U))
            lock.password = "";
        else if (text.length > 0 && text.charCodeAt(0) >= 32 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
            lock.type(text);
        else
            return;
        event.accepted = true;
    }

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
            radius: ringShape.radius
        }
    }

    // La cortina solo cubre el hueco del marco: la barra y el aro de verdad siguen a la vista hasta que se esconden.
    Item {
        anchors.fill: parent
        layer.enabled: root.capture
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: holeMask
        }

        Rectangle {
            anchors.fill: parent
            visible: root.ready
            color: Theme.sunken
        }

        Image {
            anchors.fill: parent
            visible: root.ready
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: Math.max(root.width, root.height * 1.8)
            source: root.lock.wallpapers[root.screenName] ? "file://" + root.lock.wallpapers[root.screenName] : ""
        }

        // Las ventanas: la captura del escritorio, recortada al hueco, sube y deja ver el fondo.
        Item {
            x: root.holeL
            y: root.holeT
            width: root.width - root.holeL - root.holeR
            height: root.height - root.holeT - root.holeB
            clip: true
            visible: root.capture

            ScreencopyView {
                id: shot

                x: -root.holeL
                y: -root.holeT
                opacity: 1 - root.lock.slide
                width: root.width
                height: root.height
                captureSource: root.capture && root.lock.engaged && root.lock.slide < 1 ? root.output : null
                live: false
            }
        }
    }

    FrameRing {
        id: ringShape

        anchors.fill: parent
        visible: root.ready && !root.capture
        insetL: root.hasBar && Settings.shownSide === "left" ? root.bar : Settings.frame
        insetT: root.hasBar && Settings.shownSide === "top" ? root.bar : Settings.frame
        insetR: root.hasBar && Settings.shownSide === "right" ? root.bar : Settings.frame
        insetB: root.hasBar && Settings.shownSide === "bottom" ? root.bar : Settings.frame
    }

    // Un clic fuera de los paneles solo recupera el foco del teclado.
    MouseArea {
        anchors.fill: parent
        onClicked: root.forceActiveFocus()
    }

    Connections {
        target: shot
        enabled: root.capture

        function onHasContentChanged() {
            root.lock.captured += shot.hasContent ? 1 : -1;
        }
    }

    FrameInfo {
        id: ring

        // Lo que le falta al aro para el margen de 8 px de los paneles pegados a un costado.
        readonly property real pad: Math.max(0, 8 - edge)

        side: root.hasBar ? Settings.shownSide : ""
        band: root.bar
    }

    FrameSlot {
        visible: root.hasPanels && !root.capture
        info: ring
        modal: false
        progress: root.lock.panel
        side: "top"
        flushEnd: true
        contentWidth: Math.ceil(clock.implicitWidth) + 32 + ring.pad
        contentHeight: Math.ceil(clock.implicitHeight) + 16

        LockClock {
            id: clock

            x: 20
            y: 8
        }
    }

    FrameSlot {
        visible: root.hasPanels
        info: ring
        modal: false
        progress: root.lock.panel
        contentWidth: login.implicitWidth + 16
        contentHeight: login.implicitHeight + 16

        Column {
            id: login

            x: 8
            y: 8
            spacing: 14

            LockUser {}

            PasswordField {
                id: field

                lock: root.lock
            }
        }
    }

    FrameSlot {
        visible: root.hasPanels
        info: ring
        modal: false
        progress: root.lock.panel
        flushStart: true
        contentWidth: strip.implicitWidth + 8 + ring.pad
        contentHeight: strip.implicitHeight + 16

        PowerStrip {
            id: strip

            x: ring.pad
            y: 8
        }
    }
}
