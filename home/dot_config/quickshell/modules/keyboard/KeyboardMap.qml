import QtQuick
import qs.services

// Teclado dibujado para una distribución; resalta las teclas que cambian respecto a US.
Item {
    id: root

    required property string layoutId

    readonly property int unit: 40
    readonly property var map: Keyboard.maps[layoutId] ?? ({})
    readonly property var reference: Keyboard.maps["us"] ?? ({})

    // Filas del teclado: código XKB o tecla especial { label, w }.
    readonly property var rows: [
        ["TLDE", "AE01", "AE02", "AE03", "AE04", "AE05", "AE06", "AE07", "AE08", "AE09", "AE10", "AE11", "AE12", { label: "⌫", w: 2 }],
        [{ label: "Tab", w: 1.5 }, "AD01", "AD02", "AD03", "AD04", "AD05", "AD06", "AD07", "AD08", "AD09", "AD10", "AD11", "AD12", "BKSL"],
        [{ label: "Caps", w: 1.75 }, "AC01", "AC02", "AC03", "AC04", "AC05", "AC06", "AC07", "AC08", "AC09", "AC10", "AC11", { label: "Enter", w: 2.25 }],
        [{ label: "Shift", w: 2.25 }, "AB01", "AB02", "AB03", "AB04", "AB05", "AB06", "AB07", "AB08", "AB09", "AB10", { label: "Shift", w: 2.75 }],
        [{ label: "", w: 4, gap: true }, { label: "", w: 6.25 }]
    ]

    function differs(code) {
        if (layoutId === "us")
            return false;
        const a = map[code], b = reference[code];
        return !!a && !!b && (a[0] !== b[0] || a[1] !== b[1]);
    }

    implicitWidth: unit * 15
    implicitHeight: keys.height

    Column {
        id: keys

        spacing: 4

        Repeater {
            model: root.rows

            Row {
                required property var modelData

                spacing: 0

                Repeater {
                    model: parent.modelData

                    Item {
                        id: cell

                        required property var modelData
                        readonly property bool special: typeof modelData === "object"
                        readonly property var pair: special ? ["", ""] : (root.map[modelData] ?? ["", ""])
                        readonly property bool changed: !special && root.differs(modelData)
                        readonly property bool letter: pair[1] !== "" && pair[1].toLowerCase() === pair[0]

                        width: (special ? modelData.w : 1) * root.unit
                        height: 40

                        // Hueco sin tecla (antes de la barra espaciadora).
                        Rectangle {
                            visible: !(cell.special && cell.modelData.gap)
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: 5
                            color: cell.changed ? Qt.rgba(0.48, 0.64, 0.97, 0.2) : Qt.rgba(1, 1, 1, cell.special ? 0.03 : 0.06)
                            border.width: 1
                            border.color: cell.changed ? Qt.rgba(0.48, 0.64, 0.97, 0.55) : Qt.rgba(1, 1, 1, 0.05)

                            Text {
                                anchors.centerIn: parent
                                visible: cell.special || cell.letter
                                text: cell.special ? cell.modelData.label : cell.pair[1]
                                color: cell.special ? Qt.rgba(1, 1, 1, 0.35) : cell.changed ? "#7aa2f7" : "#ffffff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: cell.special ? 10 : 14
                            }

                            // Teclas con dos símbolos: el de shift arriba, pequeño.
                            Column {
                                anchors.centerIn: parent
                                visible: !cell.special && !cell.letter
                                spacing: 0

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: cell.pair[1]
                                    color: Qt.rgba(1, 1, 1, 0.45)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: cell.pair[0]
                                    color: cell.changed ? "#7aa2f7" : "#ffffff"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
