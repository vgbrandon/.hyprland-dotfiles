import QtQuick
import qs.components

// Campo de contraseña: solo muestra un punto por carácter; las teclas las recoge la escena.
Item {
    id: root

    required property var lock

    implicitWidth: 340
    implicitHeight: 40

    MonoText {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        text: "\uf023"
        color: root.lock.status === "failed" ? "#f7768e" : "#7aa2f7"
        font.pixelSize: 16
    }

    MonoText {
        x: 38
        width: parent.width - 38 - 8
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideLeft
        text: root.lock.password.length > 0 ? "\u25cf".repeat(root.lock.password.length)
            : root.lock.status === "failed" ? "contraseña incorrecta"
            : root.lock.status === "busy" ? "comprobando…"
            : "contraseña"
        color: root.lock.password.length > 0 ? "#ffffff"
            : root.lock.status === "failed" ? "#f7768e"
            : Qt.rgba(1, 1, 1, 0.4)
        font.pixelSize: root.lock.password.length > 0 ? 14 : 13
        font.letterSpacing: root.lock.password.length > 0 ? 6 : 0
    }

    // Sacudida al fallar.
    SequentialAnimation on x {
        id: shake

        running: false
        loops: 1
        NumberAnimation { to: -10; duration: 50 }
        NumberAnimation { to: 10; duration: 80 }
        NumberAnimation { to: -6; duration: 70 }
        NumberAnimation { to: 0; duration: 50 }
    }

    Connections {
        target: root.lock

        function onStatusChanged() {
            if (root.lock.status === "failed")
                shake.restart();
        }
    }
}
