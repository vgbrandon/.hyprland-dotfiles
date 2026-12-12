import QtQuick
import qs.services

Rectangle {
    id: root

    signal closeRequested

    readonly property int padding: 14

    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    Text {
        id: title

        x: root.padding + 4
        y: root.padding + 6
        text: "NOTIFICACIONES"
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 1.5
    }

    component HeaderButton: Rectangle {
        id: button

        property string glyph
        property bool active: false

        signal clicked

        width: 28
        height: 28
        radius: Math.max(0, HyprGaps.rounding - 2)
        color: active ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, tap.pressed ? 0.12 : hover.hovered ? 0.07 : 0)

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: button.active ? "#ffffff" : Qt.rgba(1, 1, 1, 0.7)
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

    Row {
        anchors.verticalCenter: title.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: root.padding
        spacing: 4

        // «No molestar»: queda resaltado mientras está activo.
        HeaderButton {
            glyph: ""
            active: NotificationHistory.dnd
            onClicked: NotificationHistory.dnd = !NotificationHistory.dnd
        }

        HeaderButton {
            glyph: ""
            onClicked: NotificationHistory.clear()
        }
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
        x: root.padding
        y: title.y + title.height + 14
        width: parent.width - root.padding * 2
        height: parent.height - y - root.padding
        clip: true
        spacing: 8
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

        delegate: Rectangle {
            id: card

            required property int index
            required property string appName
            required property string summary
            required property string body
            required property string icon
            required property real time

            width: ListView.view.width
            height: 76
            radius: Math.max(0, HyprGaps.rounding - 2)
            color: Qt.rgba(1, 1, 1, cardHover.hovered ? 0.07 : 0.04)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.06)

            NotificationImage {
                id: cardImage

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 52
                height: 52
                source: card.icon
            }

            Column {
                anchors.left: cardImage.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Row {
                    width: parent.width
                    spacing: 8

                    Text {
                        width: parent.width - stamp.width - parent.spacing
                        text: card.summary
                        elide: Text.ElideRight
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Text {
                        id: stamp

                        text: (card.appName !== "notify-send" && card.appName !== "" ? card.appName + "  ·  " : "") + Qt.formatTime(new Date(card.time), "hh:mm")
                        color: Qt.rgba(1, 1, 1, 0.35)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }

                Text {
                    width: parent.width
                    text: card.body
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    color: Qt.rgba(1, 1, 1, 0.6)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }
            }

            HoverHandler {
                id: cardHover
            }

            // Clic en la tarjeta la quita del historial.
            TapHandler {
                onTapped: NotificationHistory.removeAt(card.index)
            }
        }
    }
}
