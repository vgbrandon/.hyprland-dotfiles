import QtQuick
import qs.components

PanelFrame {
    id: root

    property date today: new Date()
    // Mes que se muestra, como primer día de ese mes.
    property date shown: new Date(today.getFullYear(), today.getMonth(), 1)

    readonly property real cell: (width - 2) / 7
    readonly property int rowHeight: 34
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

    component Arrow: MonoText {
        signal clicked

        width: 26
        horizontalAlignment: Text.AlignHCenter
        color: arrowHover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 15

        HoverHandler {
            id: arrowHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler { onTapped: parent.clicked() }
    }

    Item {
        width: parent.width
        height: 44

        Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            MonoText {
                text: root.shown.toLocaleDateString(root.locale, "MMMM").toLowerCase()
                font.pixelSize: 15
                font.bold: true
            }

            MonoText {
                text: root.shown.getFullYear()
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 15
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            Arrow { text: "‹"; onClicked: root.shiftMonth(-1) }
            Arrow { text: "›"; onClicked: root.shiftMonth(1) }
        }
    }

    Row {
        Repeater {
            model: 7

            MonoText {
                required property int index

                width: root.cell
                height: 26
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.locale.dayName((index + 1) % 7, Locale.ShortFormat).toLowerCase()
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 10
            }
        }
    }

    Grid {
        columns: 7

        Repeater {
            model: 42

            Item {
                id: day

                required property int index
                readonly property date date: new Date(root.gridStart.getFullYear(), root.gridStart.getMonth(), root.gridStart.getDate() + index)
                readonly property bool inMonth: date.getMonth() === root.shown.getMonth()
                readonly property bool isToday: date.toDateString() === root.today.toDateString()
                readonly property bool weekend: index % 7 >= 5

                width: root.cell
                height: root.rowHeight

                // Hoy: recuadro azul tenue con borde.
                Rectangle {
                    anchors.centerIn: parent
                    width: 30
                    height: 26
                    radius: 6
                    color: day.isToday ? Qt.rgba(0.48, 0.64, 0.97, 0.15) : Qt.rgba(1, 1, 1, dayHover.hovered ? 0.05 : 0)
                    border.width: day.isToday ? 1 : 0
                    border.color: "#7aa2f7"
                }

                MonoText {
                    anchors.centerIn: parent
                    text: day.date.getDate()
                    color: day.isToday ? "#7aa2f7" : day.inMonth ? (day.weekend ? Qt.rgba(1, 1, 1, 0.45) : "#ffffff") : Qt.rgba(1, 1, 1, 0.18)
                    font.bold: day.isToday
                }

                HoverHandler { id: dayHover }
            }
        }
    }

    Sep {}

    Item {
        width: parent.width
        height: 40

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: root.today.toLocaleDateString(root.locale, "dddd, d MMMM").toLowerCase()
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 11
        }

        MonoText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "hoy"
            color: "#7aa2f7"
            opacity: todayHover.hovered ? 0.7 : 1

            HoverHandler {
                id: todayHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler { onTapped: root.reset() }
        }
    }
}
