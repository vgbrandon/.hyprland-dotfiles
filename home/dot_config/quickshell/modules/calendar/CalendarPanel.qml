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
    implicitHeight: header.height + weekdays.height + grid.height + padding * 2 + 12
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.07)

    Item {
        id: header

        x: root.padding
        y: root.padding
        width: root.cell * 7
        height: 28

        BarButton {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 24
            radius: HyprGaps.rounding
            icon: true
            text: ""
            onClicked: root.shiftMonth(-1)
        }

        BarButton {
            anchors.centerIn: parent
            implicitHeight: 24
            radius: HyprGaps.rounding
            text: root.shown.toLocaleDateString(root.locale, "MMMM yyyy")
            onClicked: root.reset()
        }

        BarButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 24
            radius: HyprGaps.rounding
            icon: true
            text: ""
            onClicked: root.shiftMonth(1)
        }
    }

    Row {
        id: weekdays

        x: root.padding
        y: header.y + header.height + 8

        Repeater {
            model: 7

            Text {
                required property int index

                width: root.cell
                height: 24
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.locale.dayName((index + 1) % 7, Locale.ShortFormat)
                color: Qt.rgba(1, 1, 1, 0.5)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }
        }
    }

    Grid {
        id: grid

        x: root.padding
        y: weekdays.y + weekdays.height + 4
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
                    radius: HyprGaps.rounding
                    color: day.isToday ? "#ffffff" : Qt.rgba(1, 1, 1, dayHover.hovered ? 0.07 : 0)

                    Behavior on color { ColorAnimation { duration: 100 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: day.date.getDate()
                    color: day.isToday ? "#1a1b26" : Qt.rgba(1, 1, 1, day.inMonth ? 1 : 0.3)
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
}
