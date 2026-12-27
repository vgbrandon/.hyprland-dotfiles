import QtQuick
import qs.components
import qs.services

Column {
    width: parent.width

    SettingRow {
        glyph: "󰥔"
        label: "formato de 24 horas"
        hint: "la barra y el panel de la hora"

        Switch {
            checked: Settings.use24h
            onToggled: Settings.setUse24h(!checked)
        }
    }

    Sep {}

    MonoText {
        x: 24
        topPadding: 16
        bottomPadding: 6
        text: "ciudades en el panel de la hora"
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 11
    }

    Repeater {
        model: Settings.cities

        SettingRow {
            required property var modelData

            glyph: "󰖟"
            label: modelData.name

            Switch {
                checked: Settings.zones.includes(parent.parent.modelData.id)
                onToggled: Settings.setZone(parent.parent.modelData.id, !checked)
            }
        }
    }
}
