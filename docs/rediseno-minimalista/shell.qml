import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property color bg: "#0f1016"
    readonly property color panel: "#1a1b26"
    readonly property color sub: Qt.rgba(1, 1, 1, 0.45)
    readonly property color text: "#ffffff"
    readonly property color main: "#7aa2f7"
    readonly property color err: "#f7768e"
    readonly property color line: Qt.rgba(1, 1, 1, 0.07)
    readonly property color frame: Qt.rgba(1, 1, 1, 0.14)
    readonly property string mono: "JetBrainsMono Nerd Font"

    component T: Text { color: root.text; font.family: root.mono; font.pixelSize: 12 }
    component Sep: Rectangle { width: parent ? parent.width : 0; height: 1; color: root.line }

    component Card: Rectangle {
        default property alias content: col.data
        property int w: 340
        width: w; height: col.height + 2
        radius: 8; color: root.panel
        border.width: 1; border.color: root.frame
        Column { id: col; x: 1; y: 1; width: parent.width - 2 }
    }

    component Toggle: Row {
        property bool on: true
        spacing: 6
        T { text: "off"; color: parent.on ? root.sub : root.text }
        T { text: "/"; color: root.sub }
        T { text: "on"; color: parent.on ? root.main : root.sub }
    }

    component Rule: Item {
        property real v: 0.6
        height: 18
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; color: root.sub; opacity: 0.45 }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * parent.v; height: 2; color: root.main }
        Rectangle { x: parent.width * parent.v - 3; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 12; radius: 1; color: root.main }
    }

    component Head: Item {
        property string title
        property string side
        property bool toggle: false
        width: parent.width; height: 44
        T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: parent.title; font.pixelSize: 15; font.bold: true }
        T { visible: !parent.toggle && parent.side !== ""; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: parent.side; color: root.sub }
        Toggle { visible: parent.toggle; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter }
    }

    component AudioBody: Column {
        width: parent.width
        Sep {}
        Item { width: parent.width; height: 92
            T { x: 18; y: 14; text: "altavoces internos"; color: root.sub; font.pixelSize: 11 }
            T { x: 18; y: 34; text: "72"; font.pixelSize: 28; color: root.main; font.bold: true }
            T { x: 62; y: 46; text: "%"; color: root.sub }
            Rule { x: 18; y: 70; width: parent.width - 36; v: 0.72 } }
        Sep {}
        Item { width: parent.width; height: 38
            T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "silenciar"; color: root.sub }
            Toggle { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; on: false } }
    }

    // Fila de ajuste con ‹ valor ›, como el mes del calendario.
    component Stepper: Item {
        property string label
        property string value
        width: parent ? parent.width : 0; height: 44
        T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: parent.label; color: root.sub }
        Row { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 0
            T { anchors.verticalCenter: parent.verticalCenter; text: "‹"; color: root.sub; font.pixelSize: 15; width: 22; horizontalAlignment: Text.AlignHCenter }
            T { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.value; width: 120; horizontalAlignment: Text.AlignHCenter }
            T { anchors.verticalCenter: parent.verticalCenter; text: "›"; color: root.sub; font.pixelSize: 15; width: 22; horizontalAlignment: Text.AlignHCenter } }
    }

    // Opción doble en texto, con el lenguaje del off / on.
    component Choice: Item {
        property string label
        property string a
        property string b
        property bool first: true
        width: parent ? parent.width : 0; height: 44
        T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: parent.label; color: root.sub }
        Row { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            T { text: parent.parent.a; color: parent.parent.first ? root.main : root.sub }
            T { text: "/"; color: root.sub }
            T { text: parent.parent.b; color: parent.parent.first ? root.sub : root.main } }
    }

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === "HDMI-A-1")
        anchors { top: true; left: true; right: true; bottom: true }
        color: root.bg
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore

        // Red de seguridad: si algo falla, se cierra solo.
        Timer { interval: 600000; running: true; onTriggered: Qt.quit() }

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()
            Keys.onPressed: event => {
                const step = event.key === Qt.Key_Down ? 120 : event.key === Qt.Key_Up ? -120 : event.key === Qt.Key_PageDown ? 700 : event.key === Qt.Key_PageUp ? -700 : 0;
                if (step !== 0) {
                    view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + step));
                    event.accepted = true;
                }
            }

            Flickable {
                id: view
                anchors.fill: parent
                contentWidth: width
                contentHeight: page.y + page.height + 60
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                TapHandler { onTapped: view.parent.forceActiveFocus() }
                flickableDirection: Flickable.VerticalFlick

                // Barra
                Rectangle {
                    x: 10; y: 10; width: view.width - 20; height: 34
                    radius: 8; color: root.panel; border.width: 1; border.color: root.frame
                    T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "󰣇"; color: root.main; font.pixelSize: 16 }
                    T { anchors.centerIn: parent; text: "14:39"; font.pixelSize: 13 }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 18
                        T { text: "󰂚"; color: root.sub; font.pixelSize: 14 }
                        T { text: "󰖔"; color: root.main; font.pixelSize: 14 }
                        T { text: "󰆊"; color: root.sub; font.pixelSize: 14 }
                        T { text: "󰄀"; color: root.sub; font.pixelSize: 14 }
                        T { text: "󰎚"; color: root.sub; font.pixelSize: 14 }
                        T { text: "󰤨"; color: root.text; font.pixelSize: 14 }
                        T { text: "󰂯"; color: root.sub; font.pixelSize: 14 }
                        T { text: "󰕾"; color: root.text; font.pixelSize: 14 }
                        Rectangle { width: 1; height: 16; color: root.line; anchors.verticalCenter: parent.verticalCenter }
                        T { text: "fri 25 dec"; color: root.main }
                        T { text: "󰐥"; color: root.err; font.pixelSize: 14 }
                    }
                }

                // Paneles de 340 px, agrupados por columnas; a la derecha el centro de notificaciones (de alto casi toda la pantalla).
                Column {
                    id: page
                    x: 40; y: 80; spacing: 28

                    T { text: "paneles de 340 px"; color: root.sub; font.pixelSize: 11 }

                    Row { spacing: 20
                        Column { spacing: 20
                            Card { 
                                Head { title: "wifi"; toggle: true }
                                Sep {}
                                Repeater { model: [["casa-5g", "▂▄▆█", "conectada", true], ["casa-2g", "▂▄▆ ", "", false], ["vecino_plus", "▂▄  ", "", false], ["cafe-libre", "▂   ", "abierta", false]]
                                    delegate: Item { width: 338; height: 38
                                        Rectangle { visible: modelData[3]; x: 8; width: 2; height: 18; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: root.main }
                                        T { x: 24; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: modelData[3] ? root.main : root.text }
                                        T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: modelData[2] + "  " + modelData[1]; color: modelData[3] ? root.main : root.sub; font.pixelSize: 11 } } }
                            }
                            Card { 
                                Head { title: "bluetooth"; toggle: true }
                                Sep {}
                                T { x: 18; topPadding: 12; bottomPadding: 6; text: "emparejados"; color: root.sub; font.pixelSize: 10 }
                                Repeater { model: [["auriculares wh-1000", "82%", true], ["teclado k380", "64%", false]]
                                    delegate: Item { width: 338; height: 36
                                        Rectangle { visible: modelData[2]; x: 8; width: 2; height: 18; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: root.main }
                                        T { x: 24; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: modelData[2] ? root.main : root.text }
                                        T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: root.sub; font.pixelSize: 11 } } }
                                Sep {}
                                T { x: 18; topPadding: 12; bottomPadding: 6; text: "cerca"; color: root.sub; font.pixelSize: 10 }
                                Repeater { model: ["jbl flip 6", "mouse mx"]
                                    delegate: Item { width: 338; height: 34
                                        T { x: 24; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: root.text } } }
                            }
                            Card { 
                                Item { width: parent.width; height: 44
                                    T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "teclado"; font.pixelSize: 15; font.bold: true }
                                    // Abre la vista del teclado de la distribución en uso.
                                    Rectangle { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 32; height: 28; radius: 6; color: kbHover.hovered ? Qt.rgba(1,1,1,0.06) : "transparent"
                                        T { anchors.centerIn: parent; text: "\uf11c"; font.pixelSize: 14 }
                                        HoverHandler { id: kbHover; cursorShape: Qt.PointingHandCursor } } }
                                Sep {}
                                T { x: 18; topPadding: 12; bottomPadding: 6; text: "distribuciones"; color: root.sub; font.pixelSize: 10 }
                                Repeater { model: [["engrammer", true], ["us", false], ["es", false]]
                                    delegate: Item { width: 338; height: 36
                                        Rectangle { visible: modelData[1]; x: 8; width: 2; height: 18; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: root.main }
                                        T { x: 24; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: modelData[1] ? root.main : root.text }
                                        T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: ["us","us","es"][index]; color: root.sub; font.pixelSize: 10 } } }
                            }
                        }
                        Column { spacing: 20
                            Card { 
                                Head { title: "audio"; toggle: true }
                                Sep {}
                                Item { width: parent.width; height: 38
                                    Row { anchors.centerIn: parent; spacing: 18
                                        T { anchors.verticalCenter: parent.verticalCenter; text: "salida"; color: root.main
                                            Rectangle { y: parent.height + 3; width: parent.width; height: 2; color: root.main } }
                                        T { anchors.verticalCenter: parent.verticalCenter; text: "entrada"; color: root.sub }
                                        T { anchors.verticalCenter: parent.verticalCenter; text: "apps"; color: root.sub } } }
                                Sep {}
                                Item { width: parent.width; height: 92
                                    T { x: 18; y: 14; text: "altavoces internos"; color: root.sub; font.pixelSize: 11 }
                                    T { x: 18; y: 34; text: "72"; font.pixelSize: 28; color: root.main; font.bold: true }
                                    T { x: 62; y: 46; text: "%"; color: root.sub }
                                    Rule { x: 18; y: 70; width: parent.width - 36; v: 0.72 } }
                            }
                            Card { 
                                Head { title: "actualizaciones"; side: "3" }
                                Sep {}
                                Repeater { model: [["linux", "7.3.9 → 7.3.10"], ["quickshell", "0.3.2 → 0.3.3"], ["hyprland", "0.57.2 → 0.57.3"]]
                                    delegate: Item { width: 338; height: 36
                                        T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: modelData[0] }
                                        T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: root.sub; font.pixelSize: 11 } } }
                                Sep {}
                                Item { width: parent.width; height: 40
                                    T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "actualizar todo"; color: root.main } }
                            }
                            Card { 
                                Item { width: parent.width; height: 110
                                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 16; text: "14:39"; font.pixelSize: 36; font.bold: true }
                                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 68; text: "viernes 25 de diciembre"; color: root.sub } }
                                Sep {}
                                Repeater { model: [["tokio", "04:39"], ["madrid", "20:39"], ["nueva york", "14:39"]]
                                    delegate: Item { width: 338; height: 34
                                        T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: root.sub }
                                        T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] } } }
                            }
                        }
                        Column { spacing: 20
                            Card { 
                                Head { title: "luz nocturna"; toggle: true }
                                Sep {}
                                Item { width: parent.width; height: 100
                                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: "4000k"; font.pixelSize: 30; color: root.main; font.bold: true }
                                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 56; text: "cálido"; color: root.sub; font.pixelSize: 11 }
                                    Rule { x: 18; y: 78; width: parent.width - 36; v: 0.37 } }
                                Sep {}
                                Item { width: parent.width; height: 40
                                    T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "20:00 → 07:00" }
                                    T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "horario"; color: root.sub } }
                            }
                            Card { 
                                // Cabecera: mes y año a la izquierda; ‹ hoy › a la derecha.
                                Item { width: parent.width; height: 44
                                    Row { x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                        T { text: "diciembre"; font.pixelSize: 15; font.bold: true }
                                        T { anchors.baseline: undefined; text: "2026"; color: root.sub; font.pixelSize: 15 } }
                                    Row { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 14
                                        T { text: "‹"; color: root.sub; font.pixelSize: 15 }
                                        T { text: "›"; color: root.sub; font.pixelSize: 15 } } }
                                Sep {}
                                Grid { x: 16; y: 10; columns: 7; width: 308
                                    Repeater { model: ["lun","mar","mié","jue","vie","sáb","dom"]
                                        delegate: T { width: 44; height: 26; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: root.sub; font.pixelSize: 10 } }
                                    Repeater { model: 42
                                        delegate: Item { width: 44; height: 34
                                            property bool inMonth: index >= 1 && index <= 31
                                            property int num: index === 0 ? 30 : index <= 31 ? index : index - 31
                                            property bool today: index === 25
                                            Rectangle { visible: parent.today; anchors.centerIn: parent; width: 32; height: 28; radius: 6; color: Qt.rgba(0.48,0.64,0.97,0.15); border.width: 1; border.color: root.main }
                                            T { anchors.centerIn: parent; text: parent.num; font.pixelSize: 12; font.bold: parent.today
                                                color: parent.today ? root.main : !parent.inMonth ? Qt.rgba(1,1,1,0.22) : (index % 7 >= 5 ? root.sub : root.text) } } } }
                                Item { width: parent.width; height: 8 }
                                Sep {}
                                Item { width: parent.width; height: 44
                                    T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "viernes, 25 de diciembre"; color: root.sub; font.pixelSize: 11 }
                                    T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "hoy"; color: root.main; font.bold: true } }
                            }
                            Card { 
                                Item { width: parent.width; height: 110
                                    T { x: 18; y: 18; text: "¿conservar los cambios?"; font.bold: true; font.pixelSize: 14 }
                                    T { x: 18; y: 44; text: "se revierten solos en 12 s"; color: root.sub; font.pixelSize: 11 }
                                    T { x: 18; y: 78; text: "revertir"; color: root.sub }
                                    T { anchors.right: parent.right; anchors.rightMargin: 18; y: 78; text: "conservar"; color: root.main } }
                            }
                        }
                        Column { spacing: 20
                            Card { 
                                Item { width: parent.width; height: 100
                                    Rectangle { x: 18; y: 18; width: 64; height: 64; radius: 8; color: "#7aa2f7" }
                                    T { x: 100; y: 18; text: "#7aa2f7"; font.pixelSize: 20; font.bold: true }
                                    T { x: 100; y: 50; text: "rgb(122, 162, 247)"; color: root.sub; font.pixelSize: 11 }
                                    T { x: 100; y: 70; text: "copiar"; color: root.main; font.pixelSize: 11 } }
                            }
                            Repeater { model: [["captura guardada", "~/Pictures/screenshots/2026-12-25.png", "󰄀", "ahora", false, 560], ["contraseña incorrecta", "casa-5g · vuelve a intentarlo", "󰤮", "2 min", true, 920], ["extraído", "juego.zip → juego", "󰈙", "5 min", false, 1280]]
                                delegate: Card {
                                    Item { width: parent.width; height: 64
                                        Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; radius: 8; color: Qt.rgba(1,1,1,0.06)
                                            T { anchors.centerIn: parent; text: modelData[2]; color: modelData[4] ? root.err : root.main; font.pixelSize: 16 } }
                                        T { x: 62; y: 14; text: modelData[0]; font.bold: true; color: modelData[4] ? root.err : root.text; width: 210; elide: Text.ElideRight }
                                        T { x: 62; y: 34; text: modelData[1]; color: root.sub; font.pixelSize: 11; width: 250; elide: Text.ElideRight }
                                        T { anchors.right: parent.right; anchors.rightMargin: 14; y: 14; text: modelData[3]; color: root.sub; font.pixelSize: 10 } } } }
                        }
                        Card { w: 340; height: 1006; clip: true
                            Head { title: "notificaciones"; side: "limpiar" }
                            Sep {}
                            Repeater { model: [["captura guardada", "ahora", "󰄀", false], ["contraseña incorrecta", "2 min", "󰤮", true], ["extraído", "5 min", "󰈙", false], ["actualizaciones disponibles", "12 min", "󰚰", false], ["batería baja", "34 min", "󰂃", true], ["nota guardada", "1 h", "󰎚", false], ["copiado al portapapeles", "1 h", "󰆏", false], ["wifi conectado", "2 h", "󰤨", false], ["luz nocturna activada", "3 h", "󰖔", false], ["captura guardada", "ayer", "󰄀", false], ["extraído", "ayer", "󰈙", false], ["bluetooth conectado", "ayer", "󰂯", false]]
                                delegate: Column { width: 338
                                    Item { width: parent.width; height: 60
                                        Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: 8; color: Qt.rgba(1,1,1,0.06)
                                            T { anchors.centerIn: parent; text: modelData[2]; color: modelData[3] ? root.err : root.main; font.pixelSize: 15 } }
                                        T { x: 60; y: 13; text: modelData[0]; font.bold: true; color: modelData[3] ? root.err : root.text; width: 190; elide: Text.ElideRight }
                                        T { x: 60; y: 33; text: "mensaje de ejemplo"; color: root.sub; font.pixelSize: 11 }
                                        T { anchors.right: parent.right; anchors.rightMargin: 14; y: 13; text: modelData[1]; color: root.sub; font.pixelSize: 10 } } } }
                        }
                    }

                    T { text: "otros tamaños"; color: root.sub; font.pixelSize: 11 }

                    Flow { width: 1840; spacing: 20
                        Item { width: 520; height: 42
                            Rectangle { anchors.fill: parent; radius: 6; color: root.panel; border.width: 1; border.color: root.frame }
                            T { x: 20; anchors.verticalCenter: parent.verticalCenter; text: "›"; color: root.main; font.pixelSize: 18 }
                            T { x: 44; anchors.verticalCenter: parent.verticalCenter; text: "cap"; font.pixelSize: 15 }
                            T { x: 44 + 3 * 9; anchors.verticalCenter: parent.verticalCenter; text: "tura de pantalla"; color: Qt.rgba(1,1,1,0.28); font.pixelSize: 15 }
                            Rectangle { x: 44 + 3 * 9 - 1; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 20; color: root.text }
                            T { anchors.right: parent.right; anchors.rightMargin: 62; anchors.verticalCenter: parent.verticalCenter; text: "tab"; color: root.sub; font.pixelSize: 11 }
                            T { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter; text: "\uf030"; color: root.main; font.pixelSize: 20 }
                        }
                        Card { w: 580
                            Row { height: 96
                                Repeater { model: [["󰐥", "apagar", false], ["󰜉", "reiniciar", true], ["󰤄", "suspender", false], ["󰍃", "cerrar sesión", false], ["󰌾", "bloquear", false]]
                                    delegate: Item { width: 115.6; height: 96
                                        T { anchors.horizontalCenter: parent.horizontalCenter; y: 20; text: modelData[0]; font.pixelSize: 26; color: modelData[2] ? root.main : root.text }
                                        T { id: lbl; anchors.horizontalCenter: parent.horizontalCenter; y: 64; text: modelData[1]; color: modelData[2] ? root.main : root.sub; font.pixelSize: 11
                                            Rectangle { visible: modelData[2]; y: parent.height + 3; width: parent.width; height: 2; radius: 1; color: root.main } } } } }
                            Sep {}
                            Item { width: parent.width; height: 30
                                T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "← → elegir   enter confirmar   esc cancelar"; color: root.sub; font.pixelSize: 10 } }
                        }
                        Repeater { model: [["normal", 0], ["con error", 640]]
                            delegate: Item { x: modelData[1]; y: 252; width: 600; height: 220
                                T { x: 0; y: 0; text: modelData[0]; color: root.sub; font.pixelSize: 11 }
                                Card { y: 22; w: 600
                                    Item { width: parent.width; height: pcol.height + 32
                                        // Un solo ritmo: 16 px de margen arriba y abajo y 16 px entre cada elemento.
                                        Column { id: pcol; x: 24; y: 16; width: parent.width - 48; spacing: 16
                                            Row { spacing: 10; height: 22
                                                T { anchors.verticalCenter: parent.verticalCenter; text: "󰌾"; color: modelData[1] === 0 ? root.main : root.err; font.pixelSize: 16 }
                                                T { anchors.verticalCenter: parent.verticalCenter; text: "autenticación necesaria"; font.pixelSize: 15; font.bold: true } }
                                            T { width: parent.width; elide: Text.ElideRight; text: modelData[1] === 0 ? "Se requiere autenticación para instalar software." : "contraseña incorrecta, inténtalo de nuevo"; color: modelData[1] === 0 ? root.sub : root.err; font.pixelSize: 11 }
                                            Rectangle { width: parent.width; height: 34; radius: 6; color: "transparent"; border.width: 1; border.color: modelData[1] === 0 ? root.main : root.err
                                                T { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] === 0 ? "● ● ● ● ● ●" : "contraseña"; color: modelData[1] === 0 ? root.text : root.sub; font.pixelSize: 12 } }
                                            Item { width: parent.width; height: 16
                                                T { anchors.right: parent.right; anchors.rightMargin: 96; text: "cancelar"; color: root.sub }
                                                T { anchors.right: parent.right; text: "autenticar"; color: root.main; font.bold: true } } } }
                                }
                            }
                        }
                        Card { w: 520
                            Head { title: "notas"; side: "+ nueva" }
                            Sep {}
                            Repeater { model: [["lista del súper", "hoy · leche, pan, café…", true], ["ideas quickshell", "ayer · tema minimalista", false], ["claves wifi", "vie · router sala", false]]
                                delegate: Item { width: 518; height: 56
                                    Rectangle { visible: modelData[2]; x: 8; width: 2; height: 18; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: root.main }
                                    T { x: 24; y: 11; text: modelData[0]; color: modelData[2] ? root.main : root.text; font.pixelSize: 13; font.bold: true }
                                    T { x: 24; y: 31; text: modelData[1]; color: root.sub; font.pixelSize: 11 } } }
                        }
                        Card { w: 1020
                            Item { width: parent.width; height: 44
                                T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "pantallas"; font.pixelSize: 15; font.bold: true }
                                T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "2 de 2 activas"; color: root.sub } }
                            Sep {}
                            Item { width: parent.width; height: 404
                                // Editor: monitores a escala
                                Item { x: 0; y: 0; width: 600; height: 404
                                    Rectangle { x: 40; y: 120; width: 220; height: 124; radius: 6; color: "transparent"; border.width: 1; border.color: root.frame
                                        Column { anchors.centerIn: parent; spacing: 3
                                            T { anchors.horizontalCenter: parent.horizontalCenter; text: "DP-4"; font.bold: true }
                                            T { anchors.horizontalCenter: parent.horizontalCenter; text: "1366 × 768"; color: root.sub; font.pixelSize: 11 } } }
                                    Rectangle { x: 270; y: 70; width: 308; height: 174; radius: 6; color: Qt.rgba(0.48,0.64,0.97,0.15); border.width: 1; border.color: root.main
                                        Column { anchors.centerIn: parent; spacing: 3
                                            T { anchors.horizontalCenter: parent.horizontalCenter; text: "HDMI-A-1"; font.bold: true; color: root.main }
                                            T { anchors.horizontalCenter: parent.horizontalCenter; text: "1920 × 1080 · principal"; color: root.main; font.pixelSize: 11 } } }
                                    T { x: 18; y: 378; text: "arrastra para colocar · clic para elegir"; color: root.sub; font.pixelSize: 10 } }
                                Rectangle { x: 600; y: 0; width: 1; height: parent.height; color: root.line }
                                // Ajustes de la pantalla elegida
                                Column { x: 601; width: parent.width - 601
                                    Item { width: parent.width; height: 44
                                        T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "HDMI-A-1"; font.bold: true }
                                        T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "LG ultrawide"; color: root.sub; font.pixelSize: 11 } }
                                    Stepper { label: "resolución"; value: "1920 × 1080" }
                                    Stepper { label: "frecuencia"; value: "60 Hz" }
                                    Stepper { label: "escala"; value: "100 %" }
                                    Stepper { label: "rotación"; value: "0°" }
                                    Stepper { label: "espejo de"; value: "ninguno" }
                                    Choice { label: "pantalla"; a: "encendida"; b: "apagada"; first: true }
                                    Choice { label: "principal"; a: "sí"; b: "no"; first: true } } }
                            Sep {}
                            Item { width: parent.width; height: 44
                                T { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "restablecer"; color: root.sub }
                                T { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "aplicar"; color: root.main; font.bold: true } }
                        }
                        Item { width: 426; height: 114
                            Item { width: 700; height: 190; scale: 0.6; transformOrigin: Item.TopLeft
                            Repeater { model: 5
                                delegate: Rectangle { property bool c: index === 2
                                    width: c ? 190 : 120; height: c ? 150 : 96; x: [0, 130, 260, 460, 590][index]; y: c ? 20 : 47; radius: 6
                                    gradient: Gradient { GradientStop { position: 0; color: ["#2b3a67","#4a2c4f","#1f4e5f","#5a3d2b","#2c4a3e"][index] } GradientStop { position: 1; color: "#15161e" } }
                                    border.width: c ? 2 : 1; border.color: c ? root.main : root.frame; opacity: c ? 1 : 0.6 } }
                        }
                        }
                        Card { w: capRow.width + 2
                            Item { width: parent.width; height: 44
                                Row { id: capRow
                                    Repeater { model: [["󰆞", "región", true], ["󰍹", "pantalla", false], ["󰖲", "ventana", false]]
                                        delegate: Item { width: item.width + 32; height: 44
                                            Row { id: item; anchors.centerIn: parent; spacing: 8
                                                T { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: modelData[2] ? root.main : root.sub; font.pixelSize: 15 }
                                                T { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: modelData[2] ? root.main : root.sub } }
                                            Rectangle { visible: modelData[2]; x: item.x; y: item.y + item.height + 3; width: item.width; height: 2; radius: 1; color: root.main } } } } }
                        }
                    }
                }
            }

            // Pista fija
            Rectangle {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 16
                width: hint.width + 24; height: 30; radius: 6; color: root.panel; border.width: 1; border.color: root.frame
                T { id: hint; anchors.centerIn: parent; text: "× cerrar   (clic en el preview para usar esc, ↑ ↓)"; color: root.sub; font.pixelSize: 11 }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Qt.quit() }
            }
        }
    }
}
