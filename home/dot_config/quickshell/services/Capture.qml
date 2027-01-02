pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property string pictures: Quickshell.env("HOME") + "/Pictures/Screenshots"
    readonly property string videos: Quickshell.env("HOME") + "/Videos/Recordings"
    readonly property bool recording: recorder.running

    property bool withAudio: false
    property int seconds: 0
    property string lastFile: ""
    property rect area: Qt.rect(0, 0, 0, 0)

    // El retardo deja tiempo a que se cierre el panel antes de capturar.
    function sh(script) {
        Quickshell.execDetached(["sh", "-c", "sleep 0.3; " + script]);
    }

    function need(tool, pkg) {
        return `command -v ${tool} >/dev/null || { notify-send "Falta ${tool}" "sudo pacman -S ${pkg}"; exit 0; }`;
    }

    // Al pulsar la notificación se abre el archivo.
    function attach(file) {
        return `-h "variant:x-kde-urls:['file://${file}']"`;
    }

    function stamp() {
        return Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
    }

    function screenshot(geometry) {
        const f = `${pictures}/${stamp()}.png`;
        sh(`mkdir -p "${pictures}"; grim -g "${geometry}" "${f}" && wl-copy < "${f}" && notify-send ${attach(f)} -i "${f}" "Captura guardada" "${f}"`);
    }

    function record(geometry) {
        if (recording)
            return;
        lastFile = `${videos}/${stamp()}.mp4`;
        const m = geometry.match(/^(-?\d+),(-?\d+) (\d+)x(\d+)$/);
        area = m ? Qt.rect(+m[1], +m[2], +m[3], +m[4]) : Qt.rect(0, 0, 0, 0);
        const audio = withAudio ? '--audio="$(pactl get-default-sink).monitor"' : "";
        // exec: la señal de parada llega a wf-recorder y no al shell.
        recorder.command = ["sh", "-c", `${need("wf-recorder", "wf-recorder")}; mkdir -p "${videos}"; sleep 0.3; exec wf-recorder -g "${geometry}" ${audio} -f "${lastFile}"`];
        seconds = 0;
        recorder.running = true;
    }

    function stopRecording() {
        recorder.signal(2);
    }

    Process {
        id: recorder

        onExited: {
            root.area = Qt.rect(0, 0, 0, 0);
            Quickshell.execDetached(["sh", "-c", `[ -s "${root.lastFile}" ] && notify-send ${root.attach(root.lastFile)} "Grabación guardada" "${root.lastFile}"`]);
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.seconds++
    }
}
