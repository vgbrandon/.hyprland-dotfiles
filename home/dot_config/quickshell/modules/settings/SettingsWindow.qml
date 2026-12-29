import QtQuick
import Quickshell
import qs.components
import qs.services

FloatingWindow {
    id: root

    property string page: "bar"
    readonly property var pages: [
        { id: "bar", glyph: "󰍜", name: "barra" },
        { id: "launcher", glyph: "󰀻", name: "menús" },
        { id: "clock", glyph: "󰥔", name: "reloj" }
    ]

    // Una FloatingWindow nace visible: sin esto los ajustes se abren en cada arranque.
    visible: false

    // Si Hyprland la cierra (cerrar ventana), visible seguiría en true y el siguiente toggle no la abriría.
    onClosed: visible = false

    // Hyprland lo flota por el título (ver rules.lua).
    title: "ajustes"
    implicitWidth: 760
    implicitHeight: 520
    minimumSize: Qt.size(640, 420)
    color: "#1a1b26"

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.visible = false

        Column {
            id: side

            width: 190
            height: parent.height

            MonoText {
                x: 24
                topPadding: 22
                bottomPadding: 18
                text: "ajustes"
                font.pixelSize: 15
                font.bold: true
            }

            Repeater {
                model: root.pages

                Item {
                    id: entry

                    required property var modelData
                    readonly property bool current: root.page === modelData.id

                    width: side.width
                    height: 36

                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(1, 1, 1, hover.hovered ? 0.04 : 0)
                    }

                    SelectBar { visible: entry.current }

                    MonoText {
                        x: 24
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        text: entry.modelData.glyph
                        color: entry.current ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.55)
                        font.pixelSize: 15
                    }

                    MonoText {
                        x: 56
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.name
                        color: entry.current ? "#7aa2f7" : "#ffffff"
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler { onTapped: root.page = entry.modelData.id }
                }
            }
        }

        Rectangle {
            x: side.width
            width: 1
            height: parent.height
            color: Qt.rgba(1, 1, 1, 0.07)
        }

        Flickable {
            x: side.width + 1
            width: parent.width - side.width - 1
            height: parent.height
            contentHeight: content.height + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content

                y: 12
                width: parent.width

                Loader {
                    width: parent.width
                    sourceComponent: root.page === "bar" ? barPage : root.page === "launcher" ? launcherPage : clockPage
                }
            }
        }
    }

    Component { id: barPage; BarPage {} }
    Component { id: launcherPage; LauncherPage {} }
    Component { id: clockPage; ClockPage {} }
}
