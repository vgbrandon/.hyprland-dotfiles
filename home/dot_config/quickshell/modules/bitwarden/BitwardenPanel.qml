import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    property int current: 0
    readonly property int rowHeight: 36

    signal copied

    function show() {
        Bitwarden.query = "";
        current = 0;
        field.text = "";
        field.forceActiveFocus();
        Bitwarden.refresh();
    }

    function pick(field) {
        const entry = Bitwarden.shown[current];
        if (!entry)
            return;
        Bitwarden.copy(entry, field);
        copied();
    }

    PanelHead {
        title: "bitwarden"
        side: Bitwarden.loading ? "cargando…" : Bitwarden.entries.length > 0 ? String(Bitwarden.entries.length) : ""
    }

    Sep {}

    Item { width: 1; height: 12 }

    Rectangle {
        x: 18
        width: parent.width - 36
        height: 34
        radius: 6
        color: "transparent"
        border.width: 1
        border.color: field.activeFocus ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

        TextInput {
            id: field

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            color: "#ffffff"
            clip: true
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            onTextChanged: {
                Bitwarden.query = text;
                root.current = 0;
            }
            onVisibleChanged: if (visible) forceActiveFocus()

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Down) {
                    root.current = Math.min(root.current + 1, Bitwarden.shown.length - 1);
                } else if (event.key === Qt.Key_Up) {
                    root.current = Math.max(root.current - 1, 0);
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.pick("password");
                } else if (event.key === Qt.Key_Tab) {
                    root.pick("username");
                } else {
                    return;
                }
                event.accepted = true;
            }

            MonoText {
                anchors.verticalCenter: parent.verticalCenter
                visible: field.text === ""
                text: "buscar"
                color: Qt.rgba(1, 1, 1, 0.35)
            }
        }
    }

    Item { width: 1; height: 12 }

    Item {
        readonly property string message: Bitwarden.error === "setup" ? "ejecuta bitwarden-setup en una terminal" : Bitwarden.error === "locked" ? "no se pudo desbloquear" : Bitwarden.loading && Bitwarden.entries.length === 0 ? "abriendo la bóveda…" : Bitwarden.shown.length === 0 ? "nada que coincida" : ""

        width: parent.width
        height: message !== "" ? 56 : 0
        visible: message !== ""

        MonoText {
            anchors.centerIn: parent
            text: parent.message
            color: Bitwarden.error !== "" ? "#f7768e" : Qt.rgba(1, 1, 1, 0.45)
        }
    }

    ListView {
        id: list

        width: parent.width
        height: Math.min(contentHeight, 7 * root.rowHeight)
        clip: true
        interactive: contentHeight > height
        model: Bitwarden.shown
        currentIndex: root.current

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property bool current: index === root.current

            width: ListView.view.width
            height: root.rowHeight

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(1, 1, 1, tap.pressed ? 0.08 : hover.hovered ? 0.04 : 0)
            }

            SelectBar { visible: row.current }

            MonoText {
                x: 24
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24 - (user.visible ? user.width + 28 : 18)
                text: row.modelData.name
                elide: Text.ElideRight
                color: row.current ? "#7aa2f7" : "#ffffff"
            }

            MonoText {
                id: user

                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 120)
                visible: row.modelData.user !== ""
                text: row.modelData.user
                elide: Text.ElideLeft
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 10
            }

            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                id: tap
                onTapped: {
                    root.current = row.index;
                    root.pick("password");
                }
            }
        }
    }

    Sep {}

    Item {
        width: parent.width
        height: 32

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "enter contraseña · tab usuario"
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }
    }
}
