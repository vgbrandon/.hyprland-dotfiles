import QtQuick
import qs.components
import qs.services

Column {
    width: parent.width

    SettingRow {
        glyph: "󰀻"
        label: "el lanzador sale desde"
        hint: "automático: abajo, o arriba si la barra está abajo"

        Choices {
            current: Settings.launcherFrom
            options: [
                { value: "auto", name: "automático" },
                { value: "top", name: "arriba" },
                { value: "bottom", name: "abajo" }
            ]
            onPicked: value => Settings.setLauncherFrom(value)
        }
    }

    Sep {}

    SettingRow {
        glyph: "󰐥"
        label: "el menú de energía sale desde"
        hint: "automático: el lado contrario a la barra"

        Choices {
            current: Settings.powerFrom
            options: [
                { value: "auto", name: "automático" },
                { value: "top", name: "arriba" },
                { value: "bottom", name: "abajo" },
                { value: "left", name: "izquierda" },
                { value: "right", name: "derecha" }
            ]
            onPicked: value => Settings.setPowerFrom(value)
        }
    }
}
