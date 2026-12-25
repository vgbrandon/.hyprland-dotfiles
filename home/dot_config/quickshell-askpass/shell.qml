import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Pide una contraseña con el estilo del shell; la escribe en ASKPASS_OUT. Cancelar sale sin escribir nada.
ShellRoot {
    id: root

    readonly property string title: Quickshell.env("ASKPASS_TITLE") || "contraseña"
    readonly property string hint: Quickshell.env("ASKPASS_HINT")
    readonly property bool failed: Quickshell.env("ASKPASS_ERROR") === "1"

    // Red de seguridad: un aviso olvidado no debe retener el teclado.
    Timer {
        interval: 120000
        running: true
        onTriggered: Qt.quit()
    }

    FileView {
        id: out

        path: Quickshell.env("ASKPASS_OUT")
        onSaved: Qt.quit()
    }

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        color: Qt.rgba(0.06, 0.06, 0.1, 0.6)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Rectangle {
            anchors.centerIn: parent
            width: 420
            height: column.height + 32
            radius: 8
            color: "#1a1b26"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)

            Column {
                id: column

                x: 24
                y: 16
                width: parent.width - 48
                spacing: 16

                Text {
                    text: root.title
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    font.bold: true
                    elide: Text.ElideRight
                    width: parent.width
                }

                Text {
                    visible: root.failed || root.hint !== ""
                    width: parent.width
                    text: root.failed ? "contraseña incorrecta" : root.hint
                    color: root.failed ? "#f7768e" : Qt.rgba(1, 1, 1, 0.45)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                Rectangle {
                    width: parent.width
                    height: 34
                    radius: 6
                    color: "transparent"
                    border.width: 1
                    border.color: root.failed ? "#f7768e" : "#7aa2f7"

                    TextInput {
                        id: field

                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                out.setText(field.text);
                            } else if (event.key === Qt.Key_Escape) {
                                Qt.quit();
                            } else {
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: 24

                    Text {
                        text: "cancelar"
                        color: Qt.rgba(1, 1, 1, 0.45)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12

                        TapHandler { onTapped: Qt.quit() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }

                    Text {
                        text: "aceptar"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12

                        TapHandler { onTapped: out.setText(field.text) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
    }
}
