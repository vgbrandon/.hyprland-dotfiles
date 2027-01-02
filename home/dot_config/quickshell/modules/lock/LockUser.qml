import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.services

// Foto (~/.face) y nombre del usuario de la sesión; sin foto, un círculo con su inicial.
Item {
    id: root

    readonly property string user: Quickshell.env("USER")
    readonly property real size: 64

    implicitWidth: 340
    implicitHeight: size + 8 + name.implicitHeight

    Item {
        id: mask

        width: root.size
        height: root.size
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: width / 2
        }
    }

    Item {
        x: Math.round((root.width - root.size) / 2)
        width: root.size
        height: root.size

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            visible: photo.status !== Image.Ready
            color: Theme.fg(0.08)

            MonoText {
                anchors.centerIn: parent
                text: root.user.charAt(0).toUpperCase()
                color: Theme.accent
                font.pixelSize: 28
            }
        }

        Image {
            id: photo

            anchors.fill: parent
            visible: status === Image.Ready
            source: "file://" + Quickshell.env("HOME") + "/.face"
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(root.size * 2, root.size * 2)
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
            }
        }
    }

    MonoText {
        id: name

        y: root.size + 8
        width: root.width
        horizontalAlignment: Text.AlignHCenter
        text: root.user
        color: Theme.fg(0.8)
        font.pixelSize: 14
    }
}
