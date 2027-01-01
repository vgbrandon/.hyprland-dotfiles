import QtQuick
import qs.services

// Resorte que conserva la velocidad: si se cambia de sentido a mitad de camino no hay salto.
QtObject {
    id: root

    property real target: 0
    property real value: 0
    property real velocity: 0
    property real stiffness: 210
    property real damping: 21

    onTargetChanged: frames.running = true

    readonly property FrameAnimation frames: FrameAnimation {
        onTriggered: {
            let dt = Math.min(frameTime, 0.05) * Settings.motion, p = root.value, v = root.velocity;
            // Pasos cortos: estable aunque se pierdan cuadros.
            while (dt > 0) {
                const s = Math.min(dt, 0.004);
                v += ((root.target - p) * root.stiffness - v * root.damping) * s;
                p += v * s;
                dt -= s;
            }
            const done = Math.abs(root.target - p) < 0.0008 && Math.abs(v) < 0.01;
            root.velocity = done ? 0 : v;
            root.value = done ? root.target : p;
            if (done)
                stop();
        }
    }
}
