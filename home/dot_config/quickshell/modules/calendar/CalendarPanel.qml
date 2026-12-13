import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root

    property date today: new Date()
    // Mes que se muestra, como primer día de ese mes.
    property date shown: new Date(today.getFullYear(), today.getMonth(), 1)

    readonly property int padding: 12
    readonly property int cell: 32
    readonly property var locale: Qt.locale()
    // Lunes primero.
    readonly property int offset: (shown.getDay() + 6) % 7
    readonly property date gridStart: new Date(shown.getFullYear(), shown.getMonth(), 1 - offset)

    function shiftMonth(delta) {
        shown = new Date(shown.getFullYear(), shown.getMonth() + delta, 1);
    }

    function reset() {
        today = new Date();
        shown = new Date(today.getFullYear(), today.getMonth(), 1);
    }

    implicitWidth: cell * 7 + padding * 2
    implicitHeight: column.height
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.07)
    clip: true

    component Separator: Rectangle {
        width: root.width
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    Column {
        id: column

        width: parent.width

        Item {
            width: parent.width
            height: 54

            Text {
                x: 16
                y: 10
                text: root.shown.toLocaleDateString(root.locale, "MMMM")
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 18
                font.bold: true
            }

            Text {
                x: 16
                y: 33
                text: root.shown.getFullYear()
                color: "#7aa2f7"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                font.letterSpacing: 1
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: root.padding
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                BarButton {
                    implicitHeight: 26
                    radius: 8
                    icon: true
                    text: ""
                    onClicked: root.shiftMonth(-1)
                }

                BarButton {
                    implicitHeight: 26
                    radius: 8
                    icon: true
                    text: ""
                    onClicked: root.shiftMonth(1)
                }
            }
        }

        Separator {}

        Row {
            x: root.padding
            topPadding: 6

            Repeater {
                model: 7

                Text {
                    required property int index

                    width: root.cell
                    height: 24
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.locale.dayName((index + 1) % 7, Locale.ShortFormat)
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                }
            }
        }

        Grid {
            x: root.padding
            bottomPadding: 8
            columns: 7

            Repeater {
                model: 42

                Item {
                    id: day

                    required property int index
                    readonly property date date: new Date(root.gridStart.getFullYear(), root.gridStart.getMonth(), root.gridStart.getDate() + index)
                    readonly property bool inMonth: date.getMonth() === root.shown.getMonth()
                    readonly property bool isToday: date.toDateString() === root.today.toDateString()

                    width: root.cell
                    height: root.cell

                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 8
                        color: day.isToday ? "#ffffff" : Qt.rgba(1, 1, 1, dayHover.hovered ? 0.07 : 0)

                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: day.date.getDate()
                        color: day.isToday ? "#1a1b26" : Qt.rgba(1, 1, 1, day.inMonth ? 0.9 : 0.25)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.bold: day.isToday
                    }

                    HoverHandler {
                        id: dayHover
                    }
                }
            }
        }

        Separator {}

        Item {
            width: parent.width
            height: 40

            Text {
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                text: root.today.toLocaleDateString(root.locale, "dddd, d MMMM")
                color: Qt.rgba(1, 1, 1, 0.6)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }

            BarButton {
                anchors.right: parent.right
                anchors.rightMargin: root.padding
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: 24
                radius: 8
                text: "Hoy"
                onClicked: root.reset()
            }
        }
    }
}
