import QtQuick
import qs.services

Rectangle {
    id: root

    readonly property int margin: 10
    readonly property int rowHeight: 30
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

    implicitWidth: 392
    implicitHeight: frame.height + margin * 2
    radius: HyprGaps.rounding
    color: "#1a1b26"
    clip: true

    // Las líneas separadoras llegan de lado a lado del marco.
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
                height: 54

                Text {
                    x: 16
                    y: 9
                    text: "Actualizaciones"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                    font.bold: true
                }

                Text {
                    x: 16
                    y: 32
                    text: Updates.error !== "" ? "Falta pacman-contrib" : Updates.checking ? "Buscando…" : Updates.count > 0 ? "Hay paquetes por actualizar" : "Todo está al día"
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                // Volver a buscar.
                Item {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 26

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: Qt.rgba(1, 1, 1, refreshTap.pressed ? 0.1 : refreshHover.hovered ? 0.06 : 0)

                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: "#ffffff"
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
            }

            Separator { visible: Updates.count > 0 || Updates.error !== "" }

            // Sin paquetes pendientes solo hay algo que mostrar si falta pacman-contrib.
            Column {
                visible: Updates.error !== ""
                width: parent.width
                topPadding: 14
                bottomPadding: 14
                spacing: 8

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Instálalo para buscar actualizaciones:"
                    color: Qt.rgba(1, 1, 1, 0.4)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: command.implicitWidth + 20
                    height: 26
                    radius: 8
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

            Item {
                width: parent.width
                height: Math.min(list.contentHeight, root.maxHeight)
                visible: Updates.count > 0

                ListView {
                    id: list

                    anchors.fill: parent
                    clip: true
                    model: root.entries
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: row

                        required property var modelData

                        width: ListView.view.width
                        height: modelData.header ? 30 : root.rowHeight

                        Text {
                            visible: row.modelData.header === true
                            x: 16
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 5
                            text: row.modelData.label ?? ""
                            color: Qt.rgba(1, 1, 1, 0.4)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.letterSpacing: 1.5
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: row.modelData.header !== true
                            color: Qt.rgba(1, 1, 1, rowHover.hovered ? 0.04 : 0)
                        }

                        HoverHandler { id: rowHover }

                        Text {
                            visible: row.modelData.header !== true
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - versions.width - 40
                            text: row.modelData.name ?? ""
                            elide: Text.ElideRight
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }

                        Text {
                            id: versions

                            visible: row.modelData.header !== true
                            anchors.right: parent.right
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 150)
                            text: (row.modelData.from ?? "") + " → " + (row.modelData.to ?? "")
                            elide: Text.ElideLeft
                            color: Qt.rgba(1, 1, 1, 0.4)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }
                    }
                }
            }

            Separator {}

            Item {
                width: parent.width
                height: 44
                opacity: Updates.count > 0 ? 1 : 0.4

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(1, 1, 1, Updates.count > 0 && upgradeTap.pressed ? 0.1 : Updates.count > 0 && upgradeHover.hovered ? 0.05 : 0)

                    Behavior on color { ColorAnimation { duration: 100 } }
                }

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
    }
}
