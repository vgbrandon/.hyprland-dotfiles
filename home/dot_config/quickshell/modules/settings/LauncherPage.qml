import QtQuick
import qs.components
import qs.services

Column {
    width: parent.width

    SettingRow {
        glyph: "󰀻"
        label: "el lanzador sale desde"
        hint: "automático: abajo, o arriba si la barra está abajo"

        Row {
            spacing: 14

            Repeater {
                model: [
                    { from: "auto", name: "automático" },
                    { from: "top", name: "arriba" },
                    { from: "bottom", name: "abajo" }
                ]

                MonoText {
                    required property var modelData

                    text: modelData.name
                    font.pixelSize: 12
                    color: Settings.launcherFrom === modelData.from ? "#7aa2f7" : hover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler { onTapped: Settings.setLauncherFrom(parent.modelData.from) }
                }
            }
        }
    }
}
