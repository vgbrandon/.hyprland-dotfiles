import QtQuick
import qs.components
import qs.services

PanelFrame {
    id: root

    readonly property int rowHeight: 34
    readonly property int maxHeight: 8 * rowHeight

    // Lista plana con una cabecera por origen.
    readonly property var entries: {
        const out = [];
        for (const aur of [false, true]) {
            const group = Updates.list.filter(p => p.aur === aur);
            if (group.length === 0)
                continue;
            out.push({ header: true, label: aur ? "aur" : "pacman" });
            for (const p of group)
                out.push(p);
        }
        return out;
    }

    PanelHead {
        title: "actualizaciones"
        side: Updates.error !== "" ? "falta pacman-contrib" : Updates.checking ? "buscando…" : Updates.count > 0 ? String(Updates.count) : "al día"

        // Volver a buscar.
        MonoText {
            text: "↻"
            font.pixelSize: 15
            color: refreshHover.hovered ? "#7aa2f7" : Qt.rgba(1, 1, 1, 0.45)

            HoverHandler {
                id: refreshHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler { onTapped: Updates.refresh() }
        }
    }

    Sep { visible: Updates.count > 0 || Updates.error !== "" }

    // Sin paquetes pendientes solo hay algo que mostrar si falta pacman-contrib.
    Column {
        visible: Updates.error !== ""
        width: parent.width
        topPadding: 14
        bottomPadding: 14
        spacing: 8

        MonoText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "instálalo para buscar actualizaciones:"
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 11
        }

        MonoText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "sudo pacman -S pacman-contrib"
            color: "#7aa2f7"
            font.pixelSize: 11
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
                height: modelData.header ? 34 : root.rowHeight

                MonoText {
                    visible: row.modelData.header === true
                    x: 18
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    text: row.modelData.label ?? ""
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 10
                }

                Rectangle {
                    anchors.fill: parent
                    visible: row.modelData.header !== true
                    color: Qt.rgba(1, 1, 1, rowHover.hovered ? 0.04 : 0)
                }

                HoverHandler { id: rowHover }

                MonoText {
                    visible: row.modelData.header !== true
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - versions.width - 46
                    text: row.modelData.name ?? ""
                    elide: Text.ElideRight
                }

                MonoText {
                    id: versions

                    visible: row.modelData.header !== true
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 150)
                    text: (row.modelData.from ?? "") + " → " + (row.modelData.to ?? "")
                    elide: Text.ElideLeft
                    color: Qt.rgba(1, 1, 1, 0.45)
                    font.pixelSize: 10
                }
            }
        }
    }

    Sep {}

    Item {
        width: parent.width
        height: 44
        opacity: Updates.count > 0 ? 1 : 0.4

        MonoText {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "actualizar todo"
            color: "#7aa2f7"
            opacity: upgradeHover.hovered && Updates.count > 0 ? 0.7 : 1
        }

        HoverHandler {
            id: upgradeHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            enabled: Updates.count > 0
            onTapped: Updates.upgrade()
        }
    }
}
