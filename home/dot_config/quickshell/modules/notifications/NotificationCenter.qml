import QtQuick
import qs.components
import qs.services

// Historial de notificaciones; el fondo es el propio marco.
Item {
    id: root

    signal opened

    function ago(ms) {
        const min = Math.floor((Date.now() - ms) / 60000);
        if (min < 1)
            return "ahora";
        if (min < 60)
            return min + " min";
        const h = Math.floor(min / 60);
        return h < 24 ? h + " h" : h < 48 ? "ayer" : Math.floor(h / 24) + " d";
    }

    Item {
        anchors.fill: parent
        clip: true

        PanelHead {
            id: header

            title: "notificaciones"

            // «No molestar»: queda en azul mientras está activo.
            MonoText {
                text: "no molestar"
                font.pixelSize: 11
                color: NotificationHistory.dnd ? Theme.accent : dndHover.hovered ? Theme.text : Theme.fg(0.45)

                HoverHandler {
                    id: dndHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler { onTapped: NotificationHistory.dnd = !NotificationHistory.dnd }
            }

            MonoText {
                text: "limpiar"
                font.pixelSize: 11
                color: clearHover.hovered ? Theme.text : Theme.fg(0.45)

                HoverHandler {
                    id: clearHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler { onTapped: NotificationHistory.clear() }
            }
        }

        Sep {
            id: headerLine

            y: header.height
        }

        MonoText {
            anchors.centerIn: parent
            visible: NotificationHistory.count === 0
            text: NotificationHistory.dnd ? "no molestar activado" : "sin notificaciones"
            color: Theme.fg(0.45)
        }

        ListView {
            y: headerLine.y + 1
            width: parent.width
            height: parent.height - y
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: NotificationHistory.model

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
                    NumberAnimation { property: "x"; from: 60; to: 0; duration: 200; easing.type: Easing.OutCubic }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "x"; to: 420; duration: 220; easing.type: Easing.InCubic }
                    NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: 200; easing.type: Easing.OutCubic }
            }

            delegate: Item {
                id: entry

                required property int index
                required property string appName
                required property string summary
                required property string body
                required property string icon
                required property real time

                width: ListView.view.width
                height: 60

                Rectangle {
                    anchors.fill: parent
                    color: Theme.fg(cardHover.hovered ? 0.04 : 0)
                }

                NotificationImage {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    source: entry.icon
                }

                MonoText {
                    x: 60
                    y: 13
                    width: parent.width - 60 - 70
                    text: entry.summary
                    elide: Text.ElideRight
                    font.bold: true
                }

                MonoText {
                    x: 60
                    y: 33
                    width: parent.width - 60 - 14
                    text: entry.body
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: Theme.fg(0.45)
                    font.pixelSize: 11
                }

                MonoText {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    y: 13
                    text: root.ago(entry.time)
                    color: Theme.fg(0.45)
                    font.pixelSize: 10
                }

                HoverHandler {
                    id: cardHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onTapped: (point, button) => {
                        if (button === Qt.LeftButton) {
                            NotificationHistory.openAt(entry.index);
                            root.opened();
                        } else {
                            NotificationHistory.removeAt(entry.index);
                        }
                    }
                }
            }
        }
    }
}
