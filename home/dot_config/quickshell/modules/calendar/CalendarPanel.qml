import QtQuick
import qs.components
import qs.services

Rectangle {
    id: root

    property date today: new Date()
    // Mes que se muestra, como primer día de ese mes.
    property date shown: new Date(today.getFullYear(), today.getMonth(), 1)

    readonly property int margin: 10
    readonly property int cell: 40
    readonly property int rowHeight: 36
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

    // Semana ISO 8601.
    function weekOf(date) {
        const t = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
        t.setUTCDate(t.getUTCDate() - ((t.getUTCDay() + 6) % 7) + 3);
        const first = new Date(Date.UTC(t.getUTCFullYear(), 0, 4));
        return 1 + Math.round(((t - first) / 86400000 - 3 + ((first.getUTCDay() + 6) % 7)) / 7);
    }

    implicitWidth: cell * 7 + 2 + margin * 2
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

    // Las líneas separadoras llegan de lado a lado del marco.
    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    component TextButton: Item {
        id: button

        property string text
        signal clicked

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.06 : 0)

            Behavior on color { ColorAnimation { duration: 100 } }
        }

        Text {
            anchors.centerIn: parent
            text: button.text
            color: "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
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

    Rectangle {
        id: frame

        x: root.margin
        y: root.margin
        width: parent.width - root.margin * 2
        height: column.height + 2
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            id: column

            x: 1
            y: 1
            width: parent.width - 2

            Item {
                width: parent.width
                height: 54

                Text {
                    x: 16
                    y: 9
                    text: root.shown.toLocaleDateString(root.locale, "MMMM")
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                    font.bold: true
                }

                Text {
                    x: 16
                    y: 32
                    text: root.shown.getFullYear()
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.letterSpacing: 1
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter

                    TextButton { width: 30; height: 26; text: ""; onClicked: root.shiftMonth(-1) }
                    TextButton { width: 30; height: 26; text: ""; onClicked: root.shiftMonth(1) }
                }
            }

            Separator {}

            Row {
                Repeater {
                    model: 7

                    Text {
                        required property int index

                        width: root.cell
                        height: 26
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: root.locale.dayName((index + 1) % 7, Locale.ShortFormat)
                        color: Qt.rgba(1, 1, 1, 0.45)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }
            }

            Separator {}

            Item {
                width: parent.width
                height: root.rowHeight * 6

                // Franja continua en la semana que contiene hoy.
                Repeater {
                    model: 6

                    Rectangle {
                        required property int index
                        readonly property bool current: {
                            for (let i = 0; i < 7; i++) {
                                const d = new Date(root.gridStart.getFullYear(), root.gridStart.getMonth(), root.gridStart.getDate() + index * 7 + i);
                                if (d.toDateString() === root.today.toDateString())
                                    return true;
                            }
                            return false;
                        }

                        y: index * root.rowHeight
                        width: parent.width
                        height: root.rowHeight
                        color: current ? Qt.rgba(0.48, 0.64, 0.97, 0.12) : "transparent"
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

                            width: root.cell
                            height: root.rowHeight

                            Rectangle {
                                anchors.centerIn: parent
                                width: 30
                                height: 30
                                radius: 8
                                color: day.isToday ? "#7aa2f7" : Qt.rgba(1, 1, 1, dayHover.hovered ? 0.07 : 0)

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
            }

            Separator {}

            Item {
                width: parent.width
                height: 40

                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Semana " + root.weekOf(root.today)
                    color: Qt.rgba(1, 1, 1, 0.6)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                TextButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 50
                    height: 26
                    text: "Hoy"
                    onClicked: root.reset()
                }
            }
        }
    }
}
