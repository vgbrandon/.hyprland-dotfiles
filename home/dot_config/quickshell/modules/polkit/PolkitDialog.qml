import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services

Rectangle {
    id: root

    required property var flow

    readonly property int padding: 20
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

        anchors.centerIn: parent
        width: 600
        height: content.height + root.padding * 2
        radius: HyprGaps.rounding
        color: "#1a1b26"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.07)

        Row {
            id: content

            x: root.padding
            y: root.padding
            width: parent.width - root.padding * 2
            spacing: 18

            Item {
                width: 48
                height: 48

                IconImage {
                    anchors.fill: parent
                    visible: source !== ""
                    source: root.flow?.iconName ? Quickshell.iconPath(root.flow?.iconName, true) : ""
                }

                Text {
                    anchors.centerIn: parent
                    visible: !root.flow?.iconName || Quickshell.iconPath(root.flow?.iconName, true) === ""
                    text: "\uf023"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 32
                }
            }

            Column {
                width: parent.width - 48 - parent.spacing
                spacing: 10

                Text {
                    text: "Autenticación necesaria"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    width: parent.width
                    text: root.flow?.message ?? ""
                    wrapMode: Text.Wrap
                    color: Qt.rgba(1, 1, 1, 0.75)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }

                Text {
                    visible: (root.flow?.identities?.length ?? 0) > 1
                    width: parent.width
                    text: "Usuario: " + (root.flow?.selectedIdentity ? (root.flow.selectedIdentity.displayName ?? root.flow.selectedIdentity.name ?? "") : "") + "   (Tab para cambiar)"
                    color: Qt.rgba(1, 1, 1, 0.5)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                Item {
                    width: parent.width
                    height: 36

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.max(0, HyprGaps.rounding)
                        color: Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: field.activeFocus ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.07)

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
                            font.pixelSize: 14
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

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: field.text === ""
                                text: root.flow?.inputPrompt || "Contraseña"
                                color: Qt.rgba(1, 1, 1, 0.4)
                                font: field.font
                            }
                        }
                    }

                }

                Text {
                    visible: text !== ""
                    width: parent.width
                    text: root.flow?.supplementaryMessage ?? ""
                    wrapMode: Text.Wrap
                    color: root.flow?.supplementaryIsError ? root.errorColor : Qt.rgba(1, 1, 1, 0.6)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8

                    Repeater {
                        model: [
                            { label: "Cancelar", primary: false },
                            { label: "Autenticar", primary: true }
                        ]

                        Rectangle {
                            id: button

                            required property var modelData

                            width: 104
                            height: 36
                            radius: Math.max(0, HyprGaps.rounding)
                            color: modelData.primary ? Qt.rgba(1, 1, 1, tap.pressed ? 0.85 : (hover.hovered ? 1 : 0.92)) : Qt.rgba(1, 1, 1, tap.pressed ? 0.14 : (hover.hovered ? 0.1 : 0.05))
                            scale: tap.pressed ? 0.95 : 1

                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutBack } }

                            Text {
                                anchors.centerIn: parent
                                text: button.modelData.label
                                color: button.modelData.primary ? "#1a1b26" : "#ffffff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                font.bold: button.modelData.primary
                            }

                            HoverHandler {
                                id: hover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                id: tap
                                onTapped: button.modelData.primary ? root.submit() : root.flow?.cancelAuthenticationRequest()
                            }
                        }
                    }
                }
            }
        }
    }
}
