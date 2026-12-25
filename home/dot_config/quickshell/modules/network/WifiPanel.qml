import QtQuick
import Quickshell.Networking
import qs.components
import qs.services

PanelFrame {
    id: root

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


    PanelHead {
        title: "wifi"
        switchable: true
        visible: NetworkState.available
        checked: NetworkState.wifiOn
        // El valor sale de NetworkManager, no de un estado propio.
        onToggled: NetworkState.setWifi(!NetworkState.wifiOn)
    }

    Sep {}

    // Cable: se muestra aunque no haya wifi, que es lo que pasa en este equipo.
    Item {
        width: parent.width
        height: NetworkState.wiredUp ? root.rowHeight : 0
        visible: NetworkState.wiredUp

        MonoText {
            x: 24
            anchors.verticalCenter: parent.verticalCenter
            text: "cable conectado"
        }

        MonoText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "󰈀"
            color: "#7aa2f7"
            font.pixelSize: 14
        }
    }

    // Estados sin lista: sin NetworkManager, sin tarjeta o con el wifi apagado.
    Item {
        readonly property string message: !NetworkState.available ? "networkmanager no está activo" : !NetworkState.wifi ? "no hay tarjeta wifi" : !NetworkState.wifiOn ? "wifi apagado" : NetworkState.networks.length === 0 ? "buscando redes…" : ""

        width: parent.width
        height: message !== "" ? 64 : 0
        visible: message !== ""

        MonoText {
            anchors.centerIn: parent
            text: parent.message
            color: Qt.rgba(1, 1, 1, 0.45)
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

        delegate: Item {
            id: row

            required property var modelData
            readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
            readonly property bool asking: root.asking === modelData
            readonly property bool menu: root.menu === modelData
            readonly property bool busy: modelData.state === ConnectionState.Connecting

            width: ListView.view.width
            height: root.rowHeight + (asking ? 44 : 0) + (menu ? 44 : 0)

            Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Rectangle {
                width: parent.width
                height: root.rowHeight
                color: Qt.rgba(1, 1, 1, tap.pressed ? 0.08 : hover.hovered ? 0.04 : 0)
            }

            SelectBar {
                visible: row.modelData.connected
                y: (root.rowHeight - height) / 2
                anchors.verticalCenter: undefined
            }

            MonoText {
                x: 24
                y: (root.rowHeight - height) / 2
                width: parent.width - 24 - 18 - (state.visible ? state.width + 10 : 0) - sig.width - 10 - (lock.visible ? 22 : 0)
                text: row.modelData.name
                elide: Text.ElideRight
                color: row.modelData.connected ? "#7aa2f7" : "#ffffff"
            }

            MonoText {
                id: sig

                anchors.right: parent.right
                anchors.rightMargin: 18
                y: (root.rowHeight - height) / 2
                text: NetworkState.signalIcon(row.modelData.signalStrength)
                color: row.modelData.connected ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 14
            }

            MonoText {
                id: lock

                anchors.right: sig.left
                anchors.rightMargin: 10
                y: (root.rowHeight - height) / 2
                visible: row.secured
                text: "󰌾"
                color: Qt.rgba(1, 1, 1, 0.35)
                font.pixelSize: 11
            }

            MonoText {
                id: state

                anchors.right: lock.visible ? lock.left : sig.left
                anchors.rightMargin: 10
                y: (root.rowHeight - height) / 2
                visible: text !== ""
                text: row.busy ? "conectando…" : row.modelData.connected ? "conectada" : row.modelData.known ? "guardada" : ""
                color: row.modelData.connected ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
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
            Row {
                x: 24
                y: root.rowHeight
                height: 44
                spacing: 24
                visible: row.menu

                Repeater {
                    model: [row.modelData.connected ? "desconectar" : "conectar", "olvidar"]

                    MonoText {
                        id: action

                        required property string modelData
                        required property int index

                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: index === 1 ? "#f7768e" : "#7aa2f7"
                        opacity: actionHover.hovered ? 0.7 : 1

                        HoverHandler {
                            id: actionHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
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

            // Clave de una red nueva: Enter conecta.
            Rectangle {
                x: 18
                y: root.rowHeight + 2
                width: parent.width - 36
                height: 34
                radius: 6
                visible: row.asking
                color: "transparent"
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

                    MonoText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: field.text === ""
                        text: "contraseña"
                        color: Qt.rgba(1, 1, 1, 0.35)
                    }
                }

                // Ver la clave mientras se escribe; no roba el foco al campo.
                MonoText {
                    id: peek

                    property bool shown: false

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: shown ? "󰈈" : "󰈉"
                    color: shown ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.5)
                    font.pixelSize: 14

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: peek.shown = !peek.shown }
                }
            }

            Connections {
                target: row.modelData

                function onConnectionFailed(reason) {
                    if (root.sent !== row.modelData) {
                        root.failure = "no se pudo conectar a " + row.modelData.name;
                        return;
                    }
                    // NetworkManager guarda la red aunque la clave sea mala; hay que olvidarla para poder pedirla otra vez.
                    root.sent = null;
                    row.modelData.forget();
                    root.failure = "contraseña incorrecta";
                    root.frozen = NetworkState.networks;
                    root.asking = row.modelData;
                }
            }
        }
    }

    MonoText {
        visible: root.failure !== ""
        width: parent.width
        height: visible ? 32 : 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.failure
        color: "#f7768e"
        font.pixelSize: 11
    }
}
