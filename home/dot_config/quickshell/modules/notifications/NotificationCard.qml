import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.services

Rectangle {
    id: root

    required property var notification

    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property string iconSource: {
        if (!notification)
            return "";
        // Quickshell entrega los iconos por nombre como «image://icon/<nombre>».
        const named = notification.image.startsWith("image://icon/") ? notification.image.substring(13) : "";
        if (notification.image !== "" && named === "")
            return notification.image;
        const icon = notification.appIcon !== "" ? notification.appIcon : named;
        if (icon === "")
            return "";
        if (icon.startsWith("color:"))
            return icon;
        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, true);
    }
    // «notify-send» es el nombre genérico de la herramienta, no dice nada.
    readonly property string appName: notification?.appName === "notify-send" ? "" : (notification?.appName ?? "")

    implicitHeight: 84
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: critical ? Qt.rgba(0.97, 0.46, 0.56, 0.7) : Qt.rgba(1, 1, 1, hover.hovered ? 0.16 : 0.08)

    Behavior on border.color { ColorAnimation { duration: 120 } }

    // Las críticas no caducan; el resto se cierra solo, y se pausa con el ratón encima.
    Timer {
        interval: root.notification?.expireTimeout > 0 ? root.notification.expireTimeout * 1000 : 6000
        running: !root.critical && !hover.hovered
        onTriggered: root.notification?.expire()
    }

    NotificationImage {
        id: image

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 56
        height: 56
        source: root.iconSource
    }

    Column {
        anchors.left: image.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Row {
            width: parent.width
            spacing: 8

            Text {
                width: parent.width - appLabel.width - (appLabel.visible ? parent.spacing : 0)
                text: root.notification?.summary ?? ""
                elide: Text.ElideRight
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                font.bold: true
            }

            Text {
                id: appLabel

                visible: root.appName !== ""
                text: root.appName
                color: Qt.rgba(1, 1, 1, 0.35)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Text {
            width: parent.width
            text: root.notification?.body ?? ""
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.StyledText
            color: Qt.rgba(1, 1, 1, 0.65)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
        }
    }

    HoverHandler {
        id: hover
    }

    // Clic: ejecuta la acción por defecto si la app la ofrece; si no, la cierra. Clic derecho siempre cierra.
    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: (point, button) => {
            const main = (root.notification?.actions ?? []).find(a => a.identifier === "default");
            if (button === Qt.LeftButton && main)
                main.invoke();
            else
                root.notification?.dismiss();
        }
    }
}
