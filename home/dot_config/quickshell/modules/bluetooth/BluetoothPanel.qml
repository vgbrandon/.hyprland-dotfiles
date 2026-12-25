import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    Binding {
        target: BluetoothState
        property: "scanning"
        value: root.visible
    }

    component Heading: MonoText {
        leftPadding: 18
        topPadding: 12
        bottomPadding: 6
        color: Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: 10
    }

    // Se puede pulsar en toda la fila; el contenido lo pone cada sección.
    component DeviceRow: Item {
        id: drow

        signal picked

        width: parent ? parent.width : 0
        height: 36

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(1, 1, 1, tap.pressed ? 0.08 : hover.hovered ? 0.04 : 0)
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: tap
            onTapped: drow.picked()
        }
    }

    PanelHead {
        title: "bluetooth"
        switchable: true
        visible: BluetoothState.available
        checked: BluetoothState.on
        // El valor sale del adaptador, no de un estado propio.
        onToggled: BluetoothState.setOn(!BluetoothState.on)
    }

    Sep { visible: BluetoothState.on }

    Heading {
        visible: BluetoothState.on && BluetoothState.paired.length > 0
        text: "emparejados"
    }

    Repeater {
        model: BluetoothState.on ? BluetoothState.paired : []

        DeviceRow {
            id: prow

            required property var modelData

            onPicked: modelData.connected ? modelData.disconnect() : modelData.connect()

            SelectBar { visible: prow.modelData.connected }

            MonoText {
                x: 24
                width: parent.width - 24 - (battery.visible ? battery.width + 28 : 18)
                anchors.verticalCenter: parent.verticalCenter
                text: prow.modelData.name
                elide: Text.ElideRight
                color: prow.modelData.connected ? "#7aa2f7" : "#ffffff"
            }

            MonoText {
                id: battery

                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: prow.modelData.batteryAvailable
                text: BluetoothState.percent(prow.modelData) + "%"
                color: BluetoothState.percent(prow.modelData) < 20 ? "#f7768e" : Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
            }
        }
    }

    Sep { visible: BluetoothState.on && BluetoothState.paired.length > 0 && BluetoothState.nearby.length > 0 }

    Heading {
        visible: BluetoothState.on && BluetoothState.nearby.length > 0
        text: "cerca"
    }

    Repeater {
        model: BluetoothState.on ? BluetoothState.nearby : []

        DeviceRow {
            id: nrow

            required property var modelData

            onPicked: BluetoothState.pairAndConnect(modelData)

            MonoText {
                x: 24
                width: parent.width - 24 - 18
                anchors.verticalCenter: parent.verticalCenter
                text: nrow.modelData.pairing ? nrow.modelData.name + " · emparejando…" : nrow.modelData.name
                elide: Text.ElideRight
            }
        }
    }

    Item {
        readonly property string message: !BluetoothState.available ? "no hay adaptador bluetooth" : !BluetoothState.on ? "bluetooth apagado" : BluetoothState.paired.length + BluetoothState.nearby.length === 0 ? "buscando dispositivos…" : ""

        width: parent.width
        height: message !== "" ? 64 : 0
        visible: message !== ""

        MonoText {
            anchors.centerIn: parent
            text: parent.message
            color: Qt.rgba(1, 1, 1, 0.45)
        }
    }

    Item { width: 1; height: BluetoothState.on ? 6 : 0 }
}
