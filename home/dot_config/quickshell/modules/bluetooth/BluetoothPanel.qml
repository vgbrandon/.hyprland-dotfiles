import QtQuick
import qs.services

Rectangle {
    id: root

    readonly property int margin: 10

    implicitWidth: 340
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Binding {
        target: BluetoothState
        property: "scanning"
        value: root.visible
    }

    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    component Heading: Text {
        leftPadding: 16
        topPadding: 10
        bottomPadding: 6
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 1.5
    }

    // Se puede pulsar en toda la fila; el contenido lo pone cada sección.
    component DeviceRow: Rectangle {
        id: drow

        signal picked

        width: parent ? parent.width : 0
        height: 34
        color: Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.05 : 0)

        Behavior on color { ColorAnimation { duration: 100 } }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: tap
            onTapped: drow.picked()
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
                height: 60

                Column {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        text: "Bluetooth"
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        font.bold: true
                    }

                    Text {
                        text: !BluetoothState.available ? "Sin adaptador" : !BluetoothState.on ? "Apagado" : BluetoothState.connected.length === 0 ? "Sin conexiones" : BluetoothState.connected.length === 1 ? "1 dispositivo conectado" : BluetoothState.connected.length + " dispositivos conectados"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }

                // Interruptor: el valor sale del adaptador, no de un estado propio.
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 38
                    height: 20
                    radius: 10
                    visible: BluetoothState.available
                    color: BluetoothState.on ? Qt.rgba(0.48, 0.64, 0.97, 0.35) : Qt.rgba(1, 1, 1, 0.1)
                    border.width: 1
                    border.color: BluetoothState.on ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.2)

                    Rectangle {
                        x: BluetoothState.on ? parent.width - width - 3 : 3
                        anchors.verticalCenter: parent.verticalCenter
                        width: 12
                        height: 12
                        radius: 6
                        color: BluetoothState.on ? "#ffffff" : Qt.rgba(1, 1, 1, 0.55)

                        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: BluetoothState.setOn(!BluetoothState.on) }
                }
            }

            Separator { visible: BluetoothState.on }

            Heading {
                visible: BluetoothState.on && BluetoothState.paired.length > 0
                text: "EMPAREJADOS"
            }

            Repeater {
                model: BluetoothState.on ? BluetoothState.paired : []

                DeviceRow {
                    id: prow

                    required property var modelData

                    onPicked: modelData.connected ? modelData.disconnect() : modelData.connect()

                    Rectangle {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: prow.modelData.connected ? "#7aa2f7" : "transparent"
                        border.width: 1
                        border.color: prow.modelData.connected ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.3)
                    }

                    Text {
                        x: 34
                        width: parent.width - 34 - (battery.visible ? battery.width + 24 : 16)
                        anchors.verticalCenter: parent.verticalCenter
                        text: prow.modelData.name
                        elide: Text.ElideRight
                        color: prow.modelData.connected ? "#ffffff" : Qt.rgba(1, 1, 1, 0.65)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Text {
                        id: battery

                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        visible: prow.modelData.batteryAvailable
                        text: "󰁹 " + BluetoothState.percent(prow.modelData) + "%"
                        color: BluetoothState.percent(prow.modelData) < 20 ? "#f7768e" : Qt.rgba(1, 1, 1, 0.55)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }
            }

            Separator { visible: BluetoothState.on && BluetoothState.paired.length > 0 && BluetoothState.nearby.length > 0 }

            Heading {
                visible: BluetoothState.on && BluetoothState.nearby.length > 0
                text: "CERCA"
            }

            Repeater {
                model: BluetoothState.on ? BluetoothState.nearby : []

                DeviceRow {
                    id: nrow

                    required property var modelData

                    onPicked: BluetoothState.pairAndConnect(modelData)

                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: BluetoothState.glyph(nrow.modelData)
                        color: Qt.rgba(1, 1, 1, 0.5)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                    }

                    Text {
                        x: 42
                        width: parent.width - 42 - 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: nrow.modelData.pairing ? nrow.modelData.name + " · emparejando…" : nrow.modelData.name
                        elide: Text.ElideRight
                        color: Qt.rgba(1, 1, 1, 0.65)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                }
            }

            Item {
                readonly property string message: !BluetoothState.available ? "No hay adaptador bluetooth" : !BluetoothState.on ? "Bluetooth apagado" : BluetoothState.paired.length + BluetoothState.nearby.length === 0 ? "Buscando dispositivos…" : ""

                width: parent.width
                height: message !== "" ? 64 : 0
                visible: message !== ""

                Text {
                    anchors.centerIn: parent
                    text: parent.message
                    color: Qt.rgba(1, 1, 1, 0.5)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }
        }
    }
}
