import QtQuick
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    signal closeRequested

    radius: HyprGaps.rounding
    color: "#1a1b26"

    component HeaderButton: Rectangle {
        id: button

        property string glyph
        property bool active: false

        signal clicked

        width: 28
        height: 28
        radius: 8
        color: active ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.06 : 0)

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: button.active ? "#ffffff" : Qt.rgba(1, 1, 1, 0.75)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: tap
            onTapped: button.clicked()
        }
    }

    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    ClippingRectangle {
        x: 10
        y: 10
        width: parent.width - 20
        height: parent.height - 20
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Item {
            anchors.fill: parent
            anchors.margins: 1

            Item {
                id: header

                width: parent.width
                height: 60

                Column {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "Notificaciones"
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        font.bold: true
                    }

                    Text {
                        text: NotificationHistory.dnd ? "No molestar activado" : NotificationHistory.count === 0 ? "Sin notificaciones" : NotificationHistory.count === 1 ? "1 notificación" : NotificationHistory.count + " notificaciones"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    // «No molestar»: queda resaltado mientras está activo.
                    HeaderButton {
                        glyph: "\uf1f6"
                        active: NotificationHistory.dnd
                        onClicked: NotificationHistory.dnd = !NotificationHistory.dnd
                    }

                    HeaderButton {
                        glyph: "\uf1f8"
                        onClicked: NotificationHistory.clear()
                    }
                }
            }

            Separator {
                id: headerLine

                y: header.height
            }

            Text {
                anchors.centerIn: parent
                visible: NotificationHistory.count === 0
                text: NotificationHistory.dnd ? "No molestar activado" : "Sin notificaciones"
                color: Qt.rgba(1, 1, 1, 0.4)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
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

                    readonly property string app: appName === "notify-send" ? "" : appName

                    width: ListView.view.width
                    height: Math.max(40, column.height) + 28 + 1

                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(1, 1, 1, cardHover.hovered ? 0.04 : 0)
                    }

                    NotificationImage {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -0.5
                        width: 40
                        height: 40
                        source: entry.icon
                    }

                    Text {
                        x: parent.width - width - 14
                        y: 12
                        text: Qt.formatTime(new Date(entry.time), "hh:mm")
                        color: Qt.rgba(1, 1, 1, 0.35)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }

                    Column {
                        id: column

                        x: 66
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -0.5
                        width: parent.width - 80
                        spacing: 2

                        Text {
                            visible: entry.app !== ""
                            text: entry.app.toUpperCase()
                            color: "#7aa2f7"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.letterSpacing: 1
                        }

                        Text {
                            width: parent.width - (entry.app === "" ? 44 : 0)
                            text: entry.summary
                            elide: Text.ElideRight
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Text {
                            width: parent.width
                            text: entry.body
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            textFormat: Text.StyledText
                            color: Qt.rgba(1, 1, 1, 0.65)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                    }

                    Separator {
                        y: parent.height - 1
                    }

                    HoverHandler {
                        id: cardHover
                    }

                    // Clic en la fila la quita del historial.
                    TapHandler {
                        onTapped: NotificationHistory.removeAt(entry.index)
                    }
                }
            }
        }
    }
}
