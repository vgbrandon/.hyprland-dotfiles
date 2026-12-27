import QtQuick
import qs.components
import qs.services

Column {
    width: parent.width

    component Step: MonoText {
        signal clicked

        color: hover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 15

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler { onTapped: parent.clicked() }
    }

    SettingRow {
        glyph: "󰍜"
        label: "posición de la barra"
        hint: "lado de la pantalla principal"

        Row {
            spacing: 14

            Repeater {
                model: [
                    { side: "top", name: "arriba" },
                    { side: "bottom", name: "abajo" },
                    { side: "left", name: "izquierda" },
                    { side: "right", name: "derecha" }
                ]

                Step {
                    required property var modelData

                    text: modelData.name
                    font.pixelSize: 12
                    color: Settings.barSide === modelData.side ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
                    onClicked: Settings.setBarSide(modelData.side)
                }
            }
        }
    }

    SettingRow {
        glyph: "󰘖"
        label: "alto de la barra"
        hint: "en píxeles"

        Step { text: "−"; onClicked: Settings.setBarHeight(Settings.barHeight - 2) }
        MonoText { text: Settings.barHeight; width: 28; horizontalAlignment: Text.AlignHCenter; color: "#7aa2f7" }
        Step { text: "+"; onClicked: Settings.setBarHeight(Settings.barHeight + 2) }
    }

    Sep {}

    MonoText {
        x: 24
        topPadding: 16
        bottomPadding: 6
        text: "botones visibles"
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 11
    }

    Repeater {
        model: Settings.buttons

        SettingRow {
            required property var modelData

            glyph: modelData.glyph
            label: modelData.name

            Switch {
                checked: Settings.shows(parent.parent.modelData.id)
                onToggled: Settings.setShown(parent.parent.modelData.id, !checked)
            }
        }
    }
}
