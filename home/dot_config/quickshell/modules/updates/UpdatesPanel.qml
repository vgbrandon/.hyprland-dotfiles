import QtQuick
import qs.services

Rectangle {
    id: root

    readonly property int padding: 10
    readonly property int rowHeight: 28
    readonly property int maxHeight: 8 * rowHeight

    // Lista plana con una cabecera por origen.
    readonly property var entries: {
        const out = [];
        for (const aur of [false, true]) {
            const group = Updates.list.filter(p => p.aur === aur);
            if (group.length === 0)
                continue;
            out.push({ header: true, label: aur ? "AUR" : "PACMAN" });
            for (const p of group)
                out.push(p);
        }
        return out;
    }

    implicitWidth: 380
    implicitHeight: footer.y + footer.height + padding
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    Text {
        id: header

        x: root.padding + 8
        y: root.padding + 6
        text: "ACTUALIZACIONES"
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 1.5
    }

    // Volver a buscar.
    Rectangle {
        anchors.verticalCenter: header.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: root.padding + 4
        width: 24
        height: 24
        radius: Math.max(0, HyprGaps.rounding - 3)
        color: Qt.rgba(1, 1, 1, refreshTap.pressed ? 0.12 : refreshHover.hovered ? 0.07 : 0)

        Text {
            anchors.centerIn: parent
            text: ""
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            rotation: Updates.checking ? spin.angle : 0

            NumberAnimation on rotation {
                id: spin

                property real angle: 0
                running: Updates.checking
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
            }
        }

        HoverHandler {
            id: refreshHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: refreshTap
            onTapped: Updates.refresh()
        }
    }

    Item {
        id: body

        x: root.padding
        y: header.y + header.height + 8
        width: parent.width - root.padding * 2
        height: Updates.count > 0 ? Math.min(list.contentHeight, root.maxHeight) : Updates.error !== "" ? 96 : 64

        Column {
            anchors.centerIn: parent
            visible: Updates.count === 0
            width: parent.width - 24
            spacing: 6

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Updates.error !== "" ? "Falta pacman-contrib" : Updates.checking ? "Buscando…" : "Todo está al día"
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }

            Text {
                visible: Updates.error !== ""
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Instálalo para buscar actualizaciones:"
                color: Qt.rgba(1, 1, 1, 0.4)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }

            Rectangle {
                visible: Updates.error !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                width: command.implicitWidth + 20
                height: 26
                radius: Math.max(0, HyprGaps.rounding - 3)
                color: Qt.rgba(1, 1, 1, 0.06)

                Text {
                    id: command

                    anchors.centerIn: parent
                    text: "sudo pacman -S pacman-contrib"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }
            }
        }

        ListView {
            id: list

            anchors.fill: parent
            visible: Updates.count > 0
            clip: true
            model: root.entries
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                required property var modelData

                width: ListView.view.width
                height: modelData.header ? 30 : root.rowHeight

                Text {
                    visible: parent.modelData.header === true
                    x: 8
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    text: parent.modelData.label ?? ""
                    color: Qt.rgba(1, 1, 1, 0.4)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.letterSpacing: 1.5
                }

                Text {
                    visible: parent.modelData.header !== true
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - versions.width - 28
                    text: parent.modelData.name ?? ""
                    elide: Text.ElideRight
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }

                Text {
                    id: versions

                    visible: parent.modelData.header !== true
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: (parent.modelData.from ?? "") + " → " + (parent.modelData.to ?? "")
                    color: Qt.rgba(1, 1, 1, 0.4)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    elide: Text.ElideLeft
                    width: Math.min(implicitWidth, 160)
                }
            }
        }
    }

    Rectangle {
        id: footer

        x: root.padding
        y: body.y + body.height + 10
        width: parent.width - root.padding * 2
        height: 36
        radius: Math.max(0, HyprGaps.rounding - 2)
        opacity: Updates.count > 0 ? 1 : 0.4
        color: Qt.rgba(1, 1, 1, Updates.count > 0 && upgradeTap.pressed ? 0.18 : Updates.count > 0 && upgradeHover.hovered ? 0.14 : 0.1)

        Text {
            anchors.centerIn: parent
            text: "Actualizar todo"
            color: "#ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.bold: true
        }

        HoverHandler {
            id: upgradeHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: upgradeTap
            enabled: Updates.count > 0
            onTapped: Updates.upgrade()
        }
    }
}
