import QtQuick
import Quickshell.Io
import qs.components
import qs.services

Rectangle {
    id: root

    // Estado de la nota abierta.
    property bool loading: false
    property bool saving: false
    property bool confirming: false
    readonly property bool open: Notes.selected !== ""
    readonly property int words: (titleField.text + " " + bodyEdit.text).split(/\s+/).filter(w => w !== "").length

    implicitWidth: 900
    implicitHeight: 540
    radius: 8
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.14)

    function show() {
        Notes.refresh();
        Notes.query = "";
        confirming = false;
    }

    // Guarda ya lo pendiente: se llama antes de cambiar de nota o cerrar.
    function flush() {
        if (!saveTimer.running)
            return;
        saveTimer.stop();
        save();
    }

    function save() {
        if (!open || loading)
            return;
        saving = true;
        note.setText("# " + titleField.text + "\n\n" + bodyEdit.text);
    }

    function pick(file) {
        if (file === Notes.selected)
            return;
        flush();
        confirming = false;
        Notes.selected = file;
    }

    FileView {
        id: note

        path: root.open ? Notes.dir + "/" + Notes.selected : ""
        blockLoading: true
        onLoaded: {
            root.loading = true;
            const lines = text().split("\n");
            const titled = lines[0].startsWith("# ") || lines[0] === "#";
            titleField.text = titled ? lines[0].replace(/^#\s?/, "") : "";
            let rest = titled ? lines.slice(1) : lines;
            if (rest[0] === "")
                rest = rest.slice(1);
            bodyEdit.text = rest.join("\n");
            root.loading = false;
            if (Notes.fresh) {
                Notes.fresh = false;
                titleField.forceActiveFocus();
                titleField.selectAll();
            }
        }
        onSaved: {
            root.saving = false;
            Notes.refresh();
        }
    }

    Timer {
        id: saveTimer

        interval: 600
        onTriggered: root.save()
    }

    Item {
        anchors.fill: parent
        clip: true

        // Lista
        Item {
            x: 1
            y: 1
            width: 299
            height: parent.height - 2

            PanelHead {
                title: "notas"

                MonoText {
                    text: "+ nueva"
                    color: addHover.hovered ? "#ffffff" : "#7aa2f7"

                    HoverHandler {
                        id: addHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            root.flush();
                            root.confirming = false;
                            Notes.create();
                        }
                    }
                }
            }

            Rectangle {
                x: 12
                y: 48
                width: parent.width - 24
                height: 32
                radius: 6
                color: "transparent"
                border.width: 1
                border.color: searchField.activeFocus ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.14)

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍉"
                    color: Qt.rgba(1, 1, 1, 0.5)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }

                TextInput {
                    id: searchField

                    anchors.fill: parent
                    anchors.leftMargin: 32
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#ffffff"
                    clip: true
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    onTextChanged: Notes.query = text

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: searchField.text === ""
                        text: "buscar"
                        color: Qt.rgba(1, 1, 1, 0.35)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                }
            }

            Sep { y: 92 }

            ListView {
                y: 93
                width: parent.width
                height: parent.height - 93
                clip: true
                interactive: contentHeight > height
                model: Notes.shown

                delegate: Item {
                    id: row

                    required property var modelData
                    readonly property bool current: modelData.file === Notes.selected

                    width: ListView.view.width
                    height: 64

                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(1, 1, 1, tap.pressed ? 0.08 : hover.hovered ? 0.04 : 0)
                    }

                    SelectBar { visible: row.current }

                    Text {
                        x: 24
                        y: 10
                        width: parent.width - 100
                        text: row.modelData.title
                        elide: Text.ElideRight
                        color: row.current ? "#7aa2f7" : "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        y: 12
                        text: Notes.when(row.modelData.mtime)
                        color: Qt.rgba(1, 1, 1, 0.4)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }

                    Text {
                        x: 24
                        y: 33
                        width: parent.width - 48
                        text: row.modelData.snippet
                        elide: Text.ElideRight
                        color: Qt.rgba(1, 1, 1, 0.45)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: tap
                        onTapped: root.pick(row.modelData.file)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: Notes.shown.length === 0
                    text: Notes.query === "" ? "sin notas" : "nada que coincida"
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }
        }

        Rectangle {
            x: 300
            y: 1
            width: 1
            height: parent.height - 2
            color: Qt.rgba(1, 1, 1, 0.07)
        }

        // Editor
        Item {
            x: 301
            y: 1
            width: parent.width - 302
            height: parent.height - 2

            Text {
                anchors.centerIn: parent
                visible: !root.open
                text: "pulsa + nueva para crear una nota"
                color: Qt.rgba(1, 1, 1, 0.45)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
            }

            Item {
                anchors.fill: parent
                visible: root.open

                TextInput {
                    id: titleField

                    x: 24
                    y: 18
                    width: parent.width - 48
                    height: 30
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#ffffff"
                    clip: true
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 20
                    font.bold: true
                    onTextChanged: if (!root.loading) saveTimer.restart()
                    // Enter pasa al cuerpo.
                    Keys.onReturnPressed: bodyEdit.forceActiveFocus()

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: titleField.text === ""
                        text: "sin título"
                        color: Qt.rgba(1, 1, 1, 0.3)
                        font: titleField.font
                    }
                }

                Sep { y: 58 }

                Flickable {
                    id: flick

                    x: 24
                    y: 70
                    width: parent.width - 48
                    height: parent.height - 70 - 34
                    contentWidth: width
                    contentHeight: bodyEdit.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    // Mantiene el cursor a la vista al escribir.
                    function follow(r) {
                        if (contentY >= r.y)
                            contentY = r.y;
                        else if (contentY + height <= r.y + r.height)
                            contentY = r.y + r.height - height;
                    }

                    TextEdit {
                        id: bodyEdit

                        width: flick.width
                        wrapMode: TextEdit.Wrap
                        color: Qt.rgba(1, 1, 1, 0.85)
                        selectionColor: Qt.rgba(0.48, 0.64, 0.97, 0.4)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        textMargin: 0
                        onTextChanged: if (!root.loading) saveTimer.restart()
                        onCursorRectangleChanged: flick.follow(cursorRectangle)
                    }
                }

                Item {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 34

                    Sep { anchors.top: parent.top }

                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.saving || saveTimer.running ? "guardando…" : "guardado"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        Text {
                            id: del

                            anchors.verticalCenter: parent.verticalCenter
                            text: root.confirming ? "¿seguro? borrar" : "borrar"
                            color: root.confirming || delHover.hovered ? "#f7768e" : Qt.rgba(1, 1, 1, 0.55)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10

                            HoverHandler {
                                id: delHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: {
                                    if (!root.confirming) {
                                        root.confirming = true;
                                        return;
                                    }
                                    root.confirming = false;
                                    saveTimer.stop();
                                    Notes.remove(Notes.selected);
                                }
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "·"
                            color: Qt.rgba(1, 1, 1, 0.3)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.words + (root.words === 1 ? " palabra" : " palabras")
                            color: Qt.rgba(1, 1, 1, 0.45)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}
