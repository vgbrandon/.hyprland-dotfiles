import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components

Rectangle {
    id: root

    required property var flow

    readonly property int padding: 16
    readonly property string errorColor: "#f7768e"

    function reset() {
        field.text = "";
        field.forceActiveFocus();
    }

    function submit() {
        if (flow?.isResponseRequired)
            flow?.submit(field.text);
    }

    function cycleIdentity() {
        const ids = flow.identities;
        if (!ids || ids.length < 2)
            return;
        flow.selectedIdentity = ids[(ids.indexOf(flow.selectedIdentity) + 1) % ids.length];
    }

    color: Qt.rgba(0.06, 0.06, 0.1, 0.6)

    Component.onCompleted: reset()

    Connections {
        target: root.flow

        function onAuthenticationFailed() {
            root.reset();
        }
    }

    Rectangle {
        id: card

        readonly property bool hasIcon: !!root.flow?.iconName && Quickshell.iconPath(root.flow.iconName, true) !== ""
        readonly property bool failed: (root.flow?.supplementaryIsError ?? false) && (root.flow?.supplementaryMessage ?? "") !== ""

        anchors.centerIn: parent
        width: 600
        height: content.height + root.padding * 2
        radius: 8
        color: "#1a1b26"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            id: content

            x: 24
            y: root.padding
            width: parent.width - 48
            spacing: 16

            Row {
                spacing: 10

                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    visible: card.hasIcon
                    source: root.flow?.iconName ? Quickshell.iconPath(root.flow?.iconName, true) : ""
                }

                MonoText {
                    visible: !card.hasIcon
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf023"
                    color: card.failed ? root.errorColor : "#7aa2f7"
                    font.pixelSize: 15
                }

                MonoText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "autenticación necesaria"
                    font.pixelSize: 15
                    font.bold: true
                }
            }

            // El error sustituye al mensaje.
            MonoText {
                width: parent.width
                text: card.failed ? root.flow.supplementaryMessage : (root.flow?.message ?? "")
                elide: Text.ElideRight
                color: card.failed ? root.errorColor : Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
            }

            MonoText {
                visible: (root.flow?.identities?.length ?? 0) > 1
                width: parent.width
                text: "usuario: " + (root.flow?.selectedIdentity ? (root.flow.selectedIdentity.displayName ?? root.flow.selectedIdentity.name ?? "") : "") + "   (tab para cambiar)"
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
            }

            Rectangle {
                width: parent.width
                height: 34
                radius: 6
                color: "transparent"
                border.width: 1
                border.color: card.failed ? root.errorColor : field.activeFocus ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

                TextInput {
                    id: field

                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    enabled: root.flow?.isResponseRequired ?? false
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "•"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                    clip: true
                    focus: true

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.submit();
                        } else if (event.key === Qt.Key_Escape) {
                            root.flow?.cancelAuthenticationRequest();
                        } else if (event.key === Qt.Key_Tab) {
                            root.cycleIdentity();
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }

                    MonoText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: (root.flow?.inputPrompt || "contraseña").toLowerCase().replace(/:\s*$/, "")
                        color: Qt.rgba(1, 1, 1, 0.35)
                        font.pixelSize: 12
                    }
                }
            }

            Row {
                anchors.right: parent.right
                spacing: 24

                Repeater {
                    model: [
                        { label: "cancelar", primary: false },
                        { label: "autenticar", primary: true }
                    ]

                    MonoText {
                        id: button

                        required property var modelData

                        text: modelData.label
                        color: modelData.primary ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
                        opacity: hover.hovered ? 0.7 : 1

                        HoverHandler {
                            id: hover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: button.modelData.primary ? root.submit() : root.flow?.cancelAuthenticationRequest()
                        }
                    }
                }
            }
        }
    }
}
