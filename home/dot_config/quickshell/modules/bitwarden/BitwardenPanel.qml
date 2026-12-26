import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    property int current: 0
    // Fila sobre la que se espera para mostrar el tooltip (-1: ninguna).
    property int tipIndex: -1
    property string tipKind: "name"
    property real tipX: 0
    readonly property bool detailing: Bitwarden.detail !== null
    readonly property int rowHeight: 36

    signal copied

    Timer {
        id: tipTimer

        property int pending: -1
        property string kind: "name"
        property real anchorX: 0

        interval: 500
        onTriggered: {
            root.tipKind = kind;
            root.tipX = anchorX;
            root.tipIndex = pending;
        }
    }

    component Input: Rectangle {
        id: box

        property alias text: edit.text
        property string placeholder
        property bool hidden
        property bool invalid
        property Item next
        readonly property alias input: edit

        signal submitted

        x: 18
        width: parent.width - 36
        height: 34
        radius: 6
        color: "transparent"
        border.width: 1
        border.color: box.invalid ? "#f7768e" : edit.activeFocus ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

        TextInput {
            id: edit

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            echoMode: box.hidden ? TextInput.Password : TextInput.Normal
            passwordCharacter: "•"
            enabled: !Bitwarden.busy
            color: "#ffffff"
            clip: true
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    box.submitted();
                } else if (event.key === Qt.Key_Tab && box.next) {
                    box.next.input.forceActiveFocus();
                } else {
                    return;
                }
                event.accepted = true;
            }

            MonoText {
                anchors.verticalCenter: parent.verticalCenter
                visible: edit.text === ""
                text: box.placeholder
                color: Qt.rgba(1, 1, 1, 0.35)
            }
        }
    }

    component CopyButton: Item {
        id: button

        property string glyph
        readonly property bool hovered: hover.hovered

        signal clicked

        width: 28
        height: 28

        MonoText {
            anchors.centerIn: parent
            text: button.glyph
            color: button.hovered ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 15
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: button.clicked()
        }
    }

    component Detail: Item {
        id: item

        property string label
        property string value
        property bool wrap
        default property alias buttons: buttonRow.data

        width: parent.width
        height: Math.max(50, valueText.implicitHeight + 32)

        MonoText {
            x: 18
            y: 8
            text: item.label
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }

        MonoText {
            id: valueText

            x: 18
            y: 25
            width: parent.width - 36 - buttonRow.width - 6
            text: item.value
            elide: item.wrap ? Text.ElideNone : Text.ElideRight
            wrapMode: item.wrap ? Text.WrapAnywhere : Text.NoWrap
        }

        Row {
            id: buttonRow

            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 16
        }
    }

    component Action: MonoText {
        readonly property alias hovered: hover.hovered

        signal clicked

        color: Qt.rgba(1, 1, 1, hover.hovered ? 0.8 : 0.45)
        font.pixelSize: 10

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: parent.clicked()
        }
    }

    function show() {
        tipIndex = -1;
        Bitwarden.closeDetail();
        // Se cerró el panel a medias para consultar la web: se conserva lo escrito y la contraseña pendiente.
        if (Bitwarden.needKey)
            return;
        Bitwarden.query = "";
        current = 0;
        field.text = "";
        secret.text = "";
        masterLogin.text = "";
        clientId.text = "";
        clientSecret.text = "";
        mail.text = Bitwarden.email;
        Bitwarden.refresh();
    }

    function submitLogin() {
        Bitwarden.login(mail.text.trim(), masterLogin.text);
    }

    function pick(field) {
        const entry = Bitwarden.shown[current];
        if (!entry)
            return;
        Bitwarden.copy(entry, field);
        copied();
    }

    PanelHead {
        title: root.detailing ? Bitwarden.detail.label : "bitwarden"
        side: root.detailing ? "" : Bitwarden.state === "ready" ? String(Bitwarden.entries.length) : Bitwarden.state === "locked" ? "bloqueado" : ""
    }

    Sep {}

    MonoText {
        visible: Bitwarden.email !== "" && Bitwarden.state !== "setup" && !root.detailing
        x: 18
        width: parent.width - 36
        topPadding: 10
        text: Bitwarden.email
        color: Qt.rgba(1, 1, 1, 0.45)
        elide: Text.ElideRight
        font.pixelSize: 11
    }

    // Bóveda bloqueada: la contraseña maestra se escribe aquí.
    Column {
        width: parent.width
        visible: Bitwarden.state === "locked"

        Item { width: 1; height: 12 }

        Rectangle {
            x: 18
            width: parent.width - 36
            height: 34
            radius: 6
            color: "transparent"
            border.width: 1
            border.color: Bitwarden.failed ? "#f7768e" : secret.activeFocus ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

            TextInput {
                id: secret

                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                enabled: !Bitwarden.busy
                color: "#ffffff"
                clip: true
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                onVisibleChanged: if (visible) forceActiveFocus()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        Bitwarden.unlock(text);
                        text = "";
                    } else {
                        return;
                    }
                    event.accepted = true;
                }

                MonoText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: secret.text === ""
                    text: Bitwarden.busy ? "desbloqueando…" : "contraseña maestra"
                    color: Qt.rgba(1, 1, 1, 0.35)
                }
            }
        }

        MonoText {
            visible: Bitwarden.failed
            x: 18
            topPadding: 8
            text: "contraseña incorrecta"
            color: "#f7768e"
            font.pixelSize: 11
        }

        Item { width: 1; height: 14 }

        Sep {}

        Item {
            width: parent.width
            height: 32

            Action {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "cerrar sesión"
                onClicked: Bitwarden.logout()
            }
        }
    }

    // Sin sesión: correo y contraseña maestra. Si Bitwarden pide la clave de API, el panel cambia a pedir solo client_id y client_secret.
    Column {
        width: parent.width
        spacing: 8
        visible: Bitwarden.state === "setup"

        Item { width: 1; height: 4 }

        Input { id: mail; visible: !Bitwarden.needKey; placeholder: "correo"; next: masterLogin; onSubmitted: next.input.forceActiveFocus() }
        Input {
            id: masterLogin

            visible: !Bitwarden.needKey
            placeholder: "contraseña maestra"
            hidden: true
            invalid: Bitwarden.loginError !== ""
            next: mail
            onSubmitted: root.submitLogin()
        }

        Action {
            visible: Bitwarden.needKey
            x: 18
            text: "¿dónde encuentro mi clave de API? ↗"
            color: Qt.rgba(0.48, 0.64, 0.97, hovered ? 1 : 0.8)
            font.pixelSize: 11
            onClicked: Qt.openUrlExternally("https://bitwarden.com/help/personal-api-key/")
        }

        Input { id: clientId; visible: Bitwarden.needKey; placeholder: "client_id"; hidden: true; next: clientSecret; onSubmitted: next.input.forceActiveFocus() }
        Input {
            id: clientSecret

            visible: Bitwarden.needKey
            placeholder: "client_secret"
            hidden: true
            invalid: Bitwarden.loginError !== ""
            next: clientId
            onSubmitted: Bitwarden.submitKey(clientId.text.trim(), text)
        }

        Row {
            visible: Bitwarden.busy
            x: 18
            spacing: 8

            MonoText {
                id: spinner

                property int frame: 0

                text: ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"][frame]
                color: "#7aa2f7"

                Timer {
                    interval: 80
                    running: spinner.visible
                    repeat: true
                    onTriggered: spinner.frame = (spinner.frame + 1) % 10
                }
            }

            MonoText {
                text: Bitwarden.status
                color: Qt.rgba(1, 1, 1, 0.65)
                font.pixelSize: 11
            }
        }

        MonoText {
            visible: Bitwarden.loginError !== ""
            x: 18
            width: parent.width - 36
            text: Bitwarden.loginError
            color: "#f7768e"
            wrapMode: Text.Wrap
            font.pixelSize: 11
        }

        Item { width: 1; height: 6 }

        Sep {}

        Item {
            width: parent.width
            height: 32

            MonoText {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                text: Bitwarden.needKey ? "tab siguiente · enter registrar" : "enter iniciar sesión"
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 10
            }

            Action {
                visible: Bitwarden.needKey
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "volver"
                onClicked: Bitwarden.cancelKey()
            }
        }
    }

    // Detalle de la entrada elegida.
    Column {
        id: detailView

        width: parent.width
        visible: root.detailing && Bitwarden.state === "ready"
        onVisibleChanged: if (visible) keys.forceActiveFocus()

        Item {
            id: keys

            width: 1
            height: 1
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape || event.key === Qt.Key_Left || event.key === Qt.Key_Backspace)
                    Bitwarden.closeDetail();
                else
                    return;
                event.accepted = true;
            }
        }

        Detail {
            visible: Bitwarden.detail !== null && Bitwarden.detail.user !== ""
            label: "usuario"
            value: Bitwarden.detail ? Bitwarden.detail.user : ""

            CopyButton {
                glyph: "󰆏"
                onClicked: { Bitwarden.copy(Bitwarden.detail, "username"); root.copied(); }
            }
        }

        Detail {
            label: "contraseña"
            value: Bitwarden.revealed !== "" ? Bitwarden.revealed : "••••••••••"
            wrap: Bitwarden.revealed !== ""

            CopyButton {
                glyph: Bitwarden.revealed !== "" ? "󰈉" : "󰈈"
                onClicked: Bitwarden.revealed !== "" ? Bitwarden.revealed = "" : Bitwarden.reveal()
            }

            CopyButton {
                glyph: "󰆏"
                onClicked: { Bitwarden.copy(Bitwarden.detail, "password"); root.copied(); }
            }
        }

        Detail {
            visible: Bitwarden.detail !== null && Bitwarden.detail.hasTotp
            label: "código de verificación"
            value: "••••••"

            CopyButton {
                glyph: "󰆏"
                onClicked: { Bitwarden.copyTotp(Bitwarden.detail); root.copied(); }
            }
        }

        Repeater {
            model: Bitwarden.detail ? Bitwarden.detail.uris : []

            Detail {
                required property string modelData

                label: "sitio web"
                value: modelData

                CopyButton {
                    glyph: "󰏌"
                    onClicked: Qt.openUrlExternally(parent.parent.value)
                }

                CopyButton {
                    glyph: "󰆏"
                    onClicked: { Bitwarden.copyText(parent.parent.value); root.copied(); }
                }
            }
        }

        Detail {
            visible: Bitwarden.detail !== null && Bitwarden.detail.folder !== ""
            label: "carpeta"
            value: Bitwarden.detail ? Bitwarden.detail.folder : ""
        }

        Detail {
            visible: Bitwarden.detail !== null && Bitwarden.detail.notes !== ""
            label: "notas"
            value: Bitwarden.detail ? Bitwarden.detail.notes : ""
            wrap: true

            CopyButton {
                glyph: "󰆏"
                onClicked: { Bitwarden.copy(Bitwarden.detail, "notes"); root.copied(); }
            }
        }

        Sep {}

        Item {
            width: parent.width
            height: 32

            Action {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "← volver"
                onClicked: Bitwarden.closeDetail()
            }
        }
    }

    Column {
        width: parent.width
        visible: (Bitwarden.state === "ready" || Bitwarden.state === "checking") && !root.detailing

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
                    root.tipIndex = -1;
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
                    } else if (event.key === Qt.Key_Right && field.cursorPosition === field.text.length && Bitwarden.shown[root.current]) {
                        Bitwarden.openDetail(Bitwarden.shown[root.current]);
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
            readonly property string message: Bitwarden.state === "checking" ? "abriendo la bóveda…" : Bitwarden.shown.length === 0 ? "nada que coincida" : ""

            width: parent.width
            height: message !== "" ? 56 : 0
            visible: message !== ""

            MonoText {
                anchors.centerIn: parent
                text: parent.message
                color: Qt.rgba(1, 1, 1, 0.45)
            }
        }

        Item {
            width: parent.width
            height: list.height

        ListView {
            id: list

            width: parent.width
            height: Math.min(contentHeight, 7 * root.rowHeight)
            clip: true
            interactive: contentHeight > height
            model: Bitwarden.shown
            currentIndex: root.current
            onContentYChanged: root.tipIndex = -1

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
                    id: nameText

                    x: 54
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 54 - actions.width - 18 - 110 - 8
                    text: row.modelData.label
                    elide: Text.ElideRight
                    color: row.current ? "#7aa2f7" : "#ffffff"

                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered) {
                                tipTimer.pending = row.index;
                                tipTimer.kind = "name";
                                tipTimer.anchorX = nameText.x;
                                tipTimer.restart();
                            } else if (tipTimer.pending === row.index && tipTimer.kind === "name") {
                                tipTimer.stop();
                                root.tipIndex = -1;
                            }
                        }
                    }
                }

                Row {
                    id: actions

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter

                    CopyButton {
                        glyph: "󰀄"
                        onClicked: {
                            root.current = row.index;
                            root.pick("username");
                        }
                    }

                    CopyButton {
                        glyph: "󰌆"
                        onClicked: {
                            root.current = row.index;
                            root.pick("password");
                        }
                    }
                }

                Item {
                    id: badge

                    readonly property string source: Bitwarden.icons[row.modelData.host] ?? ""

                    x: 24
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20

                    Image {
                        id: img

                        anchors.fill: parent
                        visible: status === Image.Ready
                        source: badge.source
                        sourceSize: Qt.size(40, 40)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: badge.source === "" || img.status !== Image.Ready
                        radius: 4
                        color: Qt.rgba(1, 1, 1, 0.08)

                        MonoText {
                            anchors.centerIn: parent
                            text: row.modelData.name.charAt(0).toUpperCase()
                            color: Qt.rgba(1, 1, 1, 0.55)
                            font.pixelSize: 11
                        }
                    }
                }

                MonoText {
                    id: user

                    anchors.right: actions.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 110
                    text: row.modelData.user
                    elide: Text.ElideRight
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 10

                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered) {
                                tipTimer.pending = row.index;
                                tipTimer.kind = "user";
                                tipTimer.anchorX = user.x;
                                tipTimer.restart();
                            } else if (tipTimer.pending === row.index && tipTimer.kind === "user") {
                                tipTimer.stop();
                                root.tipIndex = -1;
                            }
                        }
                    }
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    id: tap
                    onTapped: {
                        root.current = row.index;
                        Bitwarden.openDetail(row.modelData);
                    }
                }
            }
        }

        Rectangle {
            id: tip

            readonly property var entry: Bitwarden.shown[root.tipIndex]
            readonly property real rowTop: root.tipIndex * root.rowHeight - list.contentY

            visible: root.tipIndex >= 0 && entry !== undefined
            z: 10
            x: Math.max(8, Math.min(root.tipX - 10, parent.width - width - 8))
            width: Math.min(tipText.implicitWidth, parent.width - 56) + 20
            height: tipText.implicitHeight + 16
            y: rowTop > parent.height / 2 ? rowTop - height + 2 : rowTop + root.rowHeight - 2
            radius: 6
            color: "#24253a"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)

            MonoText {
                id: tipText

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, tip.parent.width - 56)
                wrapMode: Text.WrapAnywhere
                font.pixelSize: 11
                text: tip.entry ? (root.tipKind === "name" ? tip.entry.name : tip.entry.user) : ""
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
                text: "enter clave · tab usuario · → ver"
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 10
            }

            Action {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "bloquear"
                onClicked: Bitwarden.lock()
            }

            Action {
                anchors.right: parent.right
                anchors.rightMargin: 82
                anchors.verticalCenter: parent.verticalCenter
                text: "salir"
                onClicked: Bitwarden.logout()
            }
        }
    }
}
