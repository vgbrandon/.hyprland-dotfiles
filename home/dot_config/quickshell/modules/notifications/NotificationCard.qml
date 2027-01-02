import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.components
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
    implicitHeight: 66
    radius: 8
    color: hover.hovered ? Theme.surfaceHigh : Theme.surface
    border.width: 1
    border.color: root.critical ? Qt.alpha(Theme.red, 0.7) : Theme.fg(0.14)

    // Las críticas no caducan; el resto se cierra solo, y se pausa con el ratón encima.
    Timer {
        interval: root.notification?.expireTimeout > 0 ? root.notification.expireTimeout * 1000 : 6000
        running: !root.critical && !hover.hovered
        onTriggered: root.notification?.expire()
    }

    NotificationImage {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        source: root.iconSource
    }

    MonoText {
        x: 62
        y: 15
        width: parent.width - 62 - 70
        text: root.notification?.summary ?? ""
        elide: Text.ElideRight
        color: root.critical ? Theme.red : Theme.text
        font.bold: true
    }

    MonoText {
        x: 62
        y: 36
        width: parent.width - 62 - 14
        text: root.notification?.body ?? ""
        elide: Text.ElideRight
        textFormat: Text.PlainText
        color: Theme.fg(0.45)
        font.pixelSize: 11
    }

    MonoText {
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 15
        text: "ahora"
        color: Theme.fg(0.45)
        font.pixelSize: 10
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
