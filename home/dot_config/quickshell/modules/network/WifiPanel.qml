import QtQuick
import Quickshell.Networking
import qs.services

Rectangle {
    id: root

    readonly property int margin: 10
    readonly property int rowHeight: 38
    // Red a la que se le está pidiendo la clave, y el último fallo.
    property var asking: null
    // Las señales cambian al escanear y reordenan la lista: eso destruiría el campo de la clave a mitad de escribir.
    property var frozen: []
    property string failure: ""
    // Red a la que se acaba de enviar una clave: si falla, la clave era mala.
    property var sent: null
    // Red cuyas acciones (desconectar, olvidar…) están desplegadas.
    property var menu: null

    implicitWidth: 340
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    onVisibleChanged: {
        if (!visible) {
            asking = null;
            menu = null;
            failure = "";
        }
    }

    Binding {
        target: NetworkState
        property: "scanning"
        value: root.visible
    }

    function toggleMenu(network) {
        frozen = NetworkState.networks;
        menu = menu === network ? null : network;
    }

    component Separator: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Qt.rgba(1, 1, 1, 0.07)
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
                height: 52

                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Wi-Fi"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    font.bold: true
                }

                // Interruptor: el valor sale de NetworkManager, no de un estado propio.
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 38
                    height: 20
                    radius: 10
                    visible: NetworkState.available
                    color: NetworkState.wifiOn ? Qt.rgba(0.48, 0.64, 0.97, 0.35) : Qt.rgba(1, 1, 1, 0.1)
                    border.width: 1
                    border.color: NetworkState.wifiOn ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.2)

                    Rectangle {
                        x: NetworkState.wifiOn ? parent.width - width - 3 : 3
                        anchors.verticalCenter: parent.verticalCenter
                        width: 12
                        height: 12
                        radius: 6
                        color: NetworkState.wifiOn ? "#ffffff" : Qt.rgba(1, 1, 1, 0.55)

                        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: NetworkState.setWifi(!NetworkState.wifiOn) }
                }
            }

            Separator {}

            // Cable: se muestra aunque no haya wifi, que es lo que pasa en este equipo.
            Item {
                width: parent.width
                height: NetworkState.wiredUp ? root.rowHeight : 0
                visible: NetworkState.wiredUp

                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰈀"
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                }

                Text {
                    x: 42
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Cable conectado"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }

            Separator { visible: NetworkState.wiredUp }

            // Estados sin lista: sin NetworkManager, sin tarjeta o con el wifi apagado.
            Item {
                readonly property string message: !NetworkState.available ? "NetworkManager no está activo" : !NetworkState.wifi ? "No hay tarjeta wifi" : !NetworkState.wifiOn ? "Wi-Fi apagado" : NetworkState.networks.length === 0 ? "Buscando redes…" : ""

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

            ListView {
                id: list

                width: parent.width
                height: Math.min(contentHeight, 6.5 * root.rowHeight)
                visible: NetworkState.wifiOn && NetworkState.networks.length > 0
                clip: true
                interactive: contentHeight > height
                model: !NetworkState.wifiOn ? [] : root.asking || root.menu ? root.frozen : NetworkState.networks

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
                    readonly property bool asking: root.asking === modelData
                    readonly property bool menu: root.menu === modelData
                    readonly property bool busy: modelData.state === ConnectionState.Connecting

                    width: ListView.view.width
                    height: root.rowHeight + (asking ? 44 : 0) + (menu ? 44 : 0)
                    color: Qt.rgba(1, 1, 1, tap.pressed ? 0.1 : hover.hovered ? 0.05 : 0)

                    Behavior on color { ColorAnimation { duration: 100 } }
                    Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Text {
                        x: 16
                        y: (root.rowHeight - height) / 2
                        text: NetworkState.signalIcon(row.modelData.signalStrength)
                        color: row.modelData.connected ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.7)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                    }

                    Text {
                        x: 42
                        y: (root.rowHeight - height) / 2
                        width: parent.width - 42 - 16 - (state.visible ? state.width + 8 : 0) - (lock.visible ? 22 : 0)
                        text: row.modelData.name
                        elide: Text.ElideRight
                        color: row.modelData.connected ? "#ffffff" : Qt.rgba(1, 1, 1, 0.75)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Text {
                        id: state

                        anchors.right: lock.visible ? lock.left : parent.right
                        anchors.rightMargin: lock.visible ? 8 : 16
                        y: (root.rowHeight - height) / 2
                        visible: text !== ""
                        text: row.busy ? "Conectando…" : row.modelData.connected ? "Conectada" : row.modelData.known ? "Guardada" : ""
                        color: row.modelData.connected ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }

                    Text {
                        id: lock

                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        y: (root.rowHeight - height) / 2
                        visible: row.secured
                        text: "󰌾"
                        color: Qt.rgba(1, 1, 1, 0.4)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: tap

                        // Lo que cuelga de la fila (clave, acciones) no es de la fila: sus clics se ignoran aquí.
                        onTapped: eventPoint => {
                            if (eventPoint.position.y > root.rowHeight)
                                return;
                            root.failure = "";
                            const wasAsking = row.asking;
                            root.asking = null;
                            if (row.modelData.connected) {
                                root.toggleMenu(row.modelData);
                            } else if (row.modelData.known || !row.secured) {
                                root.menu = null;
                                row.modelData.connect();
                            } else {
                                root.menu = null;
                                root.frozen = NetworkState.networks;
                                root.asking = wasAsking ? null : row.modelData;
                            }
                        }
                    }

                    // Clic derecho en una red guardada: sus acciones (conectar, olvidar).
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        enabled: row.modelData.known
                        onTapped: eventPoint => {
                            if (eventPoint.position.y > root.rowHeight)
                                return;
                            root.failure = "";
                            root.asking = null;
                            root.toggleMenu(row.modelData);
                        }
                    }

                    // Acciones de la red: la primera depende de si está conectada; la segunda siempre olvida.
                    Rectangle {
                        x: 16
                        y: root.rowHeight - 2
                        width: parent.width - 32
                        height: 34
                        radius: 8
                        visible: row.menu
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.14)

                        Row {
                            anchors.fill: parent

                            Repeater {
                                model: [row.modelData.connected ? "Desconectar" : "Conectar", "Olvidar red"]

                                Item {
                                    id: action

                                    required property string modelData
                                    required property int index

                                    width: parent.width / 2
                                    height: parent.height

                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        radius: 7
                                        color: Qt.rgba(1, 1, 1, actionTap.pressed ? 0.1 : actionHover.hovered ? 0.05 : 0)
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: action.modelData
                                        color: action.index === 1 ? "#f7768e" : "#ffffff"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                    }

                                    Rectangle {
                                        visible: action.index === 1
                                        width: 1
                                        height: parent.height
                                        color: Qt.rgba(1, 1, 1, 0.12)
                                    }

                                    HoverHandler {
                                        id: actionHover
                                        cursorShape: Qt.PointingHandCursor
                                    }

                                    TapHandler {
                                        id: actionTap

                                        onTapped: {
                                            root.menu = null;
                                            if (action.index === 1)
                                                row.modelData.forget();
                                            else if (row.modelData.connected)
                                                row.modelData.disconnect();
                                            else
                                                row.modelData.connect();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Clave de una red nueva: Enter conecta.
                    Rectangle {
                        x: 16
                        y: root.rowHeight - 2
                        width: parent.width - 32
                        height: 34
                        radius: 8
                        visible: row.asking
                        color: Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: field.activeFocus ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

                        TextInput {
                            id: field

                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 38
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: peek.shown ? TextInput.Normal : TextInput.Password
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            // Solo con la clave oculta: en claro, el espaciado deforma el texto.
                            font.letterSpacing: peek.shown ? 0 : 3
                            focus: row.asking
                            onVisibleChanged: if (visible) forceActiveFocus()
                            Component.onCompleted: if (row.asking) forceActiveFocus()
                            onAccepted: {
                                if (text === "")
                                    return;
                                root.sent = row.modelData;
                                row.modelData.connectWithPsk(text);
                                text = "";
                                root.asking = null;
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: field.text === ""
                                text: "Contraseña"
                                color: Qt.rgba(1, 1, 1, 0.35)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }
                        }

                        // Ver la clave mientras se escribe; no roba el foco al campo.
                        Text {
                            id: peek

                            property bool shown: false

                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: shown ? "󰈈" : "󰈉"
                            color: shown ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.5)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14

                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: peek.shown = !peek.shown }
                        }
                    }

                    Connections {
                        target: row.modelData

                        function onConnectionFailed(reason) {
                            if (root.sent !== row.modelData) {
                                root.failure = "No se pudo conectar a " + row.modelData.name;
                                return;
                            }
                            // NetworkManager guarda la red aunque la clave sea mala; hay que olvidarla para poder pedirla otra vez.
                            root.sent = null;
                            row.modelData.forget();
                            root.failure = "Contraseña incorrecta";
                            root.frozen = NetworkState.networks;
                            root.asking = row.modelData;
                        }
                    }
                }
            }

            Separator { visible: root.failure !== "" }

            Text {
                visible: root.failure !== ""
                width: parent.width
                height: visible ? 32 : 0
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.failure
                color: "#f7768e"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }
        }
    }
}
