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
        glyph: "\udb83\ude09"
        label: "los fondos salen desde"
        hint: "automático: abajo, o arriba si la barra está abajo"

        Choices {
            current: Settings.wallpaperFrom
            options: [
                { value: "auto", name: "automático" },
                { value: "top", name: "arriba" },
                { value: "bottom", name: "abajo" }
            ]
            onPicked: value => Settings.setWallpaperFrom(value)
        }
    }

    Sep {}

    SettingRow {
        glyph: "\udb81\udf5a"
        label: "el visualizador de audio sale desde"
        hint: "automático: abajo, o arriba si la barra está abajo"

        Choices {
            current: Settings.visualizerFrom
            options: [
                { value: "auto", name: "automático" },
                { value: "top", name: "arriba" },
                { value: "bottom", name: "abajo" },
                { value: "off", name: "apagado" }
            ]
            onPicked: value => Settings.setVisualizerFrom(value)
        }
    }

    Sep {}

    SettingRow {
        glyph: "\udb81\udf5a"
        label: "diseño del visualizador"
        hint: "cómo se dibuja el espectro en el borde"

        Choices {
            current: Settings.visualizerStyle
            options: [
                { value: "wave", name: "onda" },
                { value: "peaks", name: "picos" },
                { value: "steps", name: "escalones" }
            ]
            onPicked: value => Settings.setVisualizerStyle(value)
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

    Sep {}

    SettingRow {
        glyph: "\udb81\udd7e"
        label: "el indicador de volumen sale desde"
        hint: "automático: el lado contrario a la barra"

        Choices {
            current: Settings.volumeFrom
            options: [
                { value: "auto", name: "automático" },
                { value: "top", name: "arriba" },
                { value: "bottom", name: "abajo" },
                { value: "left", name: "izquierda" },
                { value: "right", name: "derecha" }
            ]
            onPicked: value => Settings.setVolumeFrom(value)
        }
    }

    Sep {}

    SettingRow {
        glyph: "\uf0f3"
        label: "las notificaciones salen desde"
        hint: "siempre por un borde horizontal"

        Choices {
            current: Settings.notificationsFrom
            options: [
                { value: "top", name: "arriba" },
                { value: "bottom", name: "abajo" }
            ]
            onPicked: value => Settings.setNotificationsFrom(value)
        }
    }

    Sep {}

    SettingRow {
        glyph: "\uf0f3"
        label: "posición de las notificaciones"
        hint: "dónde se pegan a lo largo de ese borde"

        Choices {
            current: Settings.notificationsAlign
            options: [
                { value: "left", name: "izquierda" },
                { value: "center", name: "centro" },
                { value: "right", name: "derecha" }
            ]
            onPicked: value => Settings.setNotificationsAlign(value)
        }
    }
}
