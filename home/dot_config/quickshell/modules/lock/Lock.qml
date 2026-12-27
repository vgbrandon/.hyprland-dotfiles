import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.services

// Pantalla de bloqueo. Primero el escritorio se desliza fuera y deja el fondo; después la barra se repliega en el borde,
// se pide el bloqueo de sesión y salen la contraseña y los botones de energía. Al desbloquear, al revés.
Scope {
    id: root

    // Se emite al empezar a bloquear, para que el shell cierre lo que tenga abierto.
    signal locking

    // 0..1: opacidad de la escena y entrada de los paneles.
    property real veil: 0
    // Avance del deslizado de las ventanas fuera de la pantalla.
    property real slide: 0
    // Cuántas pantallas ya tienen la captura del escritorio; si no llegan, se vela con un fundido.
    property int captured: 0
    property bool captureFailed: false
    property bool started: false
    property real panel: 0
    // La cortina sigue visible aunque la sesión ya esté desbloqueada, mientras se desvanece.
    property bool engaged: false
    property string password: ""
    // "", "busy" o "failed".
    property string status: ""
    // Imagen de fondo actual de cada monitor.
    property var wallpapers: ({})
    readonly property bool busy: lockSeq.running || unlockSeq.running

    function lock() {
        if (engaged || busy)
            return;
        locking();
        password = "";
        status = "";
        query.running = true;
    }

    function type(text) {
        if (status === "busy")
            return;
        status = "";
        password += text;
    }

    function submit() {
        if (status === "busy" || password === "" || !pam.responseRequired)
            return;
        status = "busy";
        pam.respond(password);
    }

    Process {
        id: query

        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^: ([^:]+): .*image: (.+)$/);
                    if (m)
                        found[m[1]] = m[2].trim();
                }
                root.wallpapers = found;
                root.captured = 0;
                root.captureFailed = false;
                root.started = false;
                root.engaged = true;
                waitCapture.start();
            }
        }
    }

    onCapturedChanged: {
        if (engaged && !started && captured >= Quickshell.screens.length)
            begin(true);
    }

    function begin(withCapture) {
        waitCapture.stop();
        started = true;
        captureFailed = !withCapture;
        // Con captura, la escena ya es opaca y lo que se anima es el deslizado; sin ella, el fundido.
        veil = withCapture ? 1 : 0;
        slide = withCapture ? 0 : 1;
        slideAnim.duration = withCapture ? 750 : 0;
        veilAnim.duration = withCapture ? 0 : 320;
        lockSeq.start();
    }

    Timer {
        id: waitCapture

        interval: 700
        onTriggered: root.begin(false)
    }

    SequentialAnimation {
        id: lockSeq

        NumberAnimation { id: veilAnim; target: root; property: "veil"; to: 1; easing.type: Easing.InOutQuad }
        NumberAnimation { id: slideAnim; target: root; property: "slide"; to: 1; easing.type: Easing.InOutQuad }
        // Con las ventanas ya fuera, la barra se esconde y el redimensionado queda tapado por el fondo.
        NumberAnimation { target: Settings; property: "barHidden"; to: 1; duration: 200; easing.type: Easing.InCubic }
        ScriptAction { script: Settings.barAway = true }
        ScriptAction {
            script: {
                session.locked = true;
                pam.start();
            }
        }
        NumberAnimation { target: root; property: "panel"; to: 1; duration: 260; easing.type: Easing.OutCubic }
    }

    SequentialAnimation {
        id: unlockSeq

        NumberAnimation { target: root; property: "panel"; to: 0; duration: 180; easing.type: Easing.InCubic }
        // La cortina, idéntica, toma el relevo al soltar la sesión.
        ScriptAction { script: session.locked = false }
        // La barra vuelve y las ventanas se acomodan por debajo de la cortina; solo después se destapa el escritorio.
        ScriptAction { script: Settings.barAway = false }
        NumberAnimation { target: Settings; property: "barHidden"; to: 0; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "veil"; to: 0; duration: 280; easing.type: Easing.InOutQuad }
        ScriptAction {
            script: {
                root.engaged = false;
                root.slide = 0;
                root.captured = 0;
                root.password = "";
                root.status = "";
            }
        }
    }

    PamContext {
        id: pam

        config: "system-auth"
        onCompleted: result => {
            if (result === PamResult.Success) {
                pam.abort();
                root.status = "";
                unlockSeq.start();
                return;
            }
            root.password = "";
            root.status = "failed";
            retry.start();
        }
        onError: {
            root.password = "";
            root.status = "failed";
            retry.start();
        }
    }

    // Tras un fallo, PAM debe volver a empezar para pedir la contraseña otra vez.
    Timer {
        id: retry

        interval: 700
        onTriggered: pam.start()
    }

    WlSessionLock {
        id: session

        locked: false

        WlSessionLockSurface {
            LockScene {
                anchors.fill: parent
                lock: root
                screenName: screen?.name ?? ""
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: root.engaged
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            // Hyprland no debe animar esta ventana: el desvanecido lo hace la escena.
            WlrLayershell.namespace: "quickshell-edge"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            LockScene {
                anchors.fill: parent
                lock: root
                screenName: modelData.name
                output: modelData
                capture: true
            }
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
    }
}
