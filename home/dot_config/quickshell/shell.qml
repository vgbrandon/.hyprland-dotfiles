import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Polkit
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.modules.audio
import qs.modules.bluetooth
import qs.modules.calendar
import qs.modules.clock
import qs.modules.displays
import qs.modules.frame
import qs.modules.keyboard
import qs.modules.launcher
import qs.modules.lock
import qs.modules.notes
import qs.modules.network
import qs.modules.nightlight
import qs.modules.bitwarden
import qs.modules.notifications
import qs.modules.picker
import qs.modules.screenshot
import qs.modules.media
import qs.modules.stats
import qs.modules.updates
import qs.modules.polkit
import qs.modules.power
import qs.modules.settings
import qs.modules.visualizer
import qs.modules.volume
import qs.modules.wallpaper
import qs.services

ShellRoot {
    id: shell

    property bool launcherOpen: false
    property bool wallpaperOpen: false
    property bool pickerOpen: false
    property bool powerOpen: false
    property bool displaysOpen: false
    property bool notesOpen: false
    property string notesScreen: ""
    property string displaysScreen: ""
    // Distribución que se está viendo en grande (vacío = cerrado).
    property string keyboardView: ""
    property string keyboardScreen: ""
    property bool centerOpen: false
    property string centerScreen: ""
    property string powerScreen: ""
    property bool shotOpen: false
    property var shotWindows: []
    property string shotMode: "region"
    property string shotScreen: ""
    property string shotAction: "screenshot"
    property bool shotDragging: false
    property point shotPress
    property point shotCursor
    readonly property rect shotRect: Qt.rect(Math.min(shotPress.x, shotCursor.x), Math.min(shotPress.y, shotCursor.y), Math.abs(shotCursor.x - shotPress.x), Math.abs(shotCursor.y - shotPress.y))

    function shotFile(name) {
        return Quickshell.env("XDG_RUNTIME_DIR") + "/qs-shot-" + name + ".ppm";
    }
    readonly property string pickerFile: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-picker.ppm"

    // Congela el monitor con el foco y, cuando la imagen está en disco, abre el selector.
    function startPicker() {
        if (pickerOpen || grabber.running)
            return;
        grabber.command = ["grim", "-t", "ppm", "-o", Hyprland.focusedMonitor?.name ?? "", pickerFile];
        grabber.running = true;
    }

    // Congela el monitor y lista sus ventanas para el modo «Ventana».
    function shotDone(geometry) {
        if (shotAction === "record")
            Capture.record(geometry);
        else
            Capture.screenshot(geometry);
    }

    // El monitor se decide por donde está el cursor: el foco de Hyprland puede quedarse en el otro.
    function startShot(action) {
        if (shotOpen || shotGrabber.running || cursor.running)
            return;
        shotAction = action ?? "screenshot";
        cursor.running = true;
    }

    Process {
        id: cursor

        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [x, y] = text.trim().split(/,\s*/).map(Number);
                const s = Quickshell.screens.find(s => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height) ?? Quickshell.screens[0];
                shell.shotScreen = s.name;
                shell.shotMode = "region";
                shell.shotDragging = false;
                shotGrabber.command = ["sh", "-c", 'for o in "$@"; do grim -t ppm -o "$o" "$XDG_RUNTIME_DIR/qs-shot-$o.ppm" || exit 1; done', "sh"].concat(Quickshell.screens.map(o => o.name));
                shotGrabber.running = true;
            }
        }
    }

    Process {
        id: shotGrabber

        onExited: code => {
            if (code !== 0)
                return;
            clients.running = true;
        }
    }

    Process {
        id: clients

        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const visible = Hyprland.monitors.values.map(m => m.activeWorkspace?.id);
                shell.shotWindows = JSON.parse(text).filter(c => c.mapped && !c.hidden && visible.includes(c.workspace.id)).sort((a, b) => a.focusHistoryID - b.focusHistoryID);
                shell.shotOpen = true;
            }
        }
    }

    IpcHandler {
        target: "screenshot"

        function open(): void {
            shell.startShot("screenshot");
        }
    }

    IpcHandler {
        target: "displays"

        function toggle(): void {
            shell.displaysScreen = Hyprland.focusedMonitor?.name ?? "";
            shell.displaysOpen = !shell.displaysOpen;
        }
    }

    IpcHandler {
        target: "notes"

        function toggle(): void {
            shell.notesScreen = Hyprland.focusedMonitor?.name ?? "";
            shell.notesOpen = !shell.notesOpen;
        }
    }

    IpcHandler {
        target: "notifications"

        function clear(): void {
            NotificationHistory.clear();
        }

        function toggle(): void {
            shell.centerScreen = Hyprland.focusedMonitor?.name ?? "";
            shell.centerOpen = !shell.centerOpen;
            NotificationHistory.unread = 0;
        }
    }

    IpcHandler {
        target: "updates"

        function refresh(): void {
            Updates.refresh();
        }
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            shell.powerScreen = Hyprland.focusedMonitor?.name ?? "";
            shell.powerOpen = !shell.powerOpen;
        }
    }

    IpcHandler {
        target: "record"

        function toggle(): void {
            if (Capture.recording)
                Capture.stopRecording();
            else
                shell.startShot("record");
        }
    }

    Process {
        id: grabber

        onExited: code => shell.pickerOpen = code === 0
    }

    IpcHandler {
        target: "picker"

        function pick(): void {
            shell.startPicker();
        }
    }

    Timer {
        id: shotLater

        interval: 200
        onTriggered: shell.startShot("screenshot")
    }

    IpcHandler {
        target: "settings"

        function toggle(): void {
            settingsWindow.visible = !settingsWindow.visible;
        }
    }

    SettingsWindow {
        id: settingsWindow
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            shell.launcherOpen = !shell.launcherOpen;
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            shell.launcherOpen = false;
            shell.wallpaperOpen = !shell.wallpaperOpen;
        }
    }

    Lock {
        onLocking: {
            shell.launcherOpen = false;
            shell.powerOpen = false;
            shell.wallpaperOpen = false;
            shell.centerOpen = false;
            shell.notesOpen = false;
            shell.displaysOpen = false;
            shell.keyboardView = "";
        }
    }

    NotificationServer {
        id: notifications

        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        onNotification: n => {
            NotificationHistory.add(n);
            // Con «No molestar» solo se muestran las críticas.
            n.tracked = !NotificationHistory.dnd || n.urgency === NotificationUrgency.Critical;
        }
    }

    PolkitAgent {
        id: polkitAgent
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Variants {
        model: Quickshell.screens

        Frame {
            required property var modelData

            screen: modelData
            side: modelData.name === Monitors.main ? Settings.shownSide : ""
            size: Settings.barHeight
        }
    }

    // Reservan el sitio de la barra en el lado donde está; así la barra no tiene que cambiar de ventana al moverse.
    Variants {
        model: Quickshell.screens.filter(s => s.name === Monitors.main)

        Scope {
            id: reserve

            required property var modelData

            Variants {
                model: ["top", "bottom", "left", "right"]

                PanelWindow {
                    required property string modelData

                    screen: reserve.modelData
                    anchors.top: modelData === "top"
                    anchors.bottom: modelData === "bottom"
                    anchors.left: modelData === "left"
                    anchors.right: modelData === "right"
                    implicitWidth: 1
                    implicitHeight: 1
                    color: "transparent"
                    exclusiveZone: Settings.ready && Settings.shownSide === modelData && !Settings.barAway ? Settings.barHeight - Settings.frame : 0
                    WlrLayershell.layer: WlrLayer.Bottom
                    mask: Region {}
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens.filter(s => s.name === Monitors.main)

        PanelWindow {
            required property var modelData
            screen: modelData

            id: barWindow

            // A pantalla completa para que cambiar de lado no reconfigure la ventana (parpadeaba); el espacio lo reservan las ventanas de abajo.
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            mask: Region { item: slot }

            // Al cambiar de lado la barra se esconde en su borde y reaparece desde el nuevo.
            property int settle: 0

            SequentialAnimation {
                id: moveBar

                NumberAnimation { target: Settings; property: "barHidden"; to: 1; duration: 200; easing.type: Easing.InCubic }
                ScriptAction {
                    script: {
                        const axis = Settings.vertical;
                        Settings.shownSide = Settings.barSide;
                        barWindow.settle = axis !== Settings.vertical ? 380 : 0;
                    }
                }
                // Cambiar de eje redimensiona las ventanas y el compositor se atasca: la barra espera a que termine para entrar fluida.
                PauseAnimation { duration: barWindow.settle }
                NumberAnimation { target: Settings; property: "barHidden"; to: 0; duration: 260; easing.type: Easing.OutCubic }
            }

            Connections {
                target: Settings

                function onBarSideChanged() {
                    if (Settings.ready && Settings.barSide !== Settings.shownSide)
                        moveBar.restart();
                }
            }

            // Hueco que ocupa la barra, ya desplazado por la animación.
            Item {
                id: slot

                readonly property real shift: Settings.barHidden * Settings.barHeight
                width: Settings.vertical ? Settings.barHeight : barWindow.width
                height: Settings.vertical ? barWindow.height : Settings.barHeight
                x: Settings.shownSide === "right" ? barWindow.width - width + shift : Settings.shownSide === "left" ? -shift : 0
                y: Settings.shownSide === "bottom" ? barWindow.height - height + shift : Settings.shownSide === "top" ? -shift : 0
            }

            color: "transparent"

            Rectangle {
                id: bar

                // Alto de cada celda: el de la barra menos su borde.
                readonly property int cell: Settings.barHeight - 2
                readonly property int padding: -2
                readonly property int innerRadius: 0

                // En vertical se dibuja horizontal y se gira 90° sobre su esquina: arriba queda el lanzador.
                width: Settings.vertical ? slot.height : slot.width
                height: Settings.barHeight
                x: slot.x + (Settings.vertical ? slot.width : 0)
                y: slot.y
                rotation: Settings.vertical ? 90 : 0
                transformOrigin: Item.TopLeft
                radius: 0
                color: "#1a1b26"

                // Los botones son celdas pegadas dentro del borde de la barra.
                ClippingRectangle {
                    id: strip

                    width: bar.width
                    height: bar.height
                    radius: 0
                    color: "transparent"

                Item {
                    anchors.fill: parent
                    anchors.margins: 1

                BarButton {
                    id: logoButton

                    textColor: "#7aa2f7"

                    // Los extremos se adentran 1 px bajo el borde: el recorte deja ese píxel sin cubrir.
                    anchors.left: parent.left
                    anchors.leftMargin: 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 16
                    icon: true
                    active: shell.launcherOpen
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.wallpaperOpen = false;
                        shell.launcherOpen = !shell.launcherOpen;
                    }
                    text: ""
                }

                BarButton {
                    id: clockButton

                    textColor: "#ffffff"

                    // En vertical no hay sitio al centro: los botones de la derecha llegan hasta ahí.
                    x: Settings.vertical ? logoButton.width + bar.padding : Math.round((parent.width - width) / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    active: clockPopup.visible
                    text: Qt.formatTime(clock.date, Settings.use24h ? "HH:mm" : "h:mm AP")
                    onClicked: {
                        if (clockPopup.visible) {
                            clockPopup.visible = false;
                        } else {
                            clockPanel.refresh();
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: bitwardenButton

                    shown: Settings.shows("bitwarden")
                    anchors.right: nightButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: bitwardenPopup.visible
                    text: "󰌋"
                    onClicked: {
                        if (bitwardenPopup.visible) {
                            bitwardenPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                            keyboardPopup.visible = false;
                            wifiPopup.visible = false;
                            bluetoothPopup.visible = false;
                            audioPopup.visible = false;
                            nightPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            bitwardenPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: nightButton

                    shown: Settings.shows("night")
                    anchors.right: bellButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: nightPopup.visible
                    textColor: NightLight.active ? "#ffb86c" : Qt.rgba(1, 1, 1, 0.55)
                    text: "󰖔"
                    onClicked: {
                        if (nightPopup.visible) {
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                            keyboardPopup.visible = false;
                            wifiPopup.visible = false;
                            bluetoothPopup.visible = false;
                            audioPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            nightPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: bellButton

                    shown: Settings.shows("bell")
                    anchors.right: mediaButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.centerOpen
                    textColor: NotificationHistory.dnd ? Qt.rgba(1, 1, 1, 0.45) : "#ffffff"
                    text: NotificationHistory.dnd ? "" : ""
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        updatesPopup.visible = false;
                        statsPopup.visible = false;
                        mediaPopup.visible = false;
                        shell.powerOpen = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.centerScreen = modelData.name;
                        shell.centerOpen = !shell.centerOpen;
                        NotificationHistory.unread = 0;
                    }

                    // Punto de «sin leer».
                    Rectangle {
                        visible: NotificationHistory.unread > 0 && !shell.centerOpen
                        x: parent.width - 11
                        y: 5
                        width: 6
                        height: 6
                        radius: 3
                        color: "#f7768e"
                    }
                }

                BarButton {
                    id: mediaButton

                    shown: Settings.shows("media")
                    anchors.right: statsButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: mediaPopup.visible
                    textColor: Media.player ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
                    text: Media.playing ? "\udb81\udc0a" : "\udb81\udf5a"
                    onClicked: {
                        if (mediaPopup.visible) {
                            mediaPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            keyboardPopup.visible = false;
                            wifiPopup.visible = false;
                            bluetoothPopup.visible = false;
                            audioPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            mediaPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: statsButton

                    shown: Settings.shows("stats")
                    anchors.right: updatesButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: statsPopup.visible
                    text: "󰍛"
                    onClicked: {
                        if (statsPopup.visible) {
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            keyboardPopup.visible = false;
                            wifiPopup.visible = false;
                            bluetoothPopup.visible = false;
                            audioPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            statsPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: updatesButton

                    shown: Settings.shows("updates")
                    anchors.right: colorButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: updatesPopup.visible
                    // Del blanco al amarillo según cuántas actualizaciones hay pendientes.
                    textColor: Qt.rgba(1 + (0.88 - 1) * Updates.urgency, 1 + (0.69 - 1) * Updates.urgency, 1 + (0.41 - 1) * Updates.urgency, 1)
                    text: "󰮯"
                    onClicked: {
                        if (updatesPopup.visible) {
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            shell.powerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            updatesPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: colorButton

                    shown: Settings.shows("color")
                    anchors.right: captureButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    text: ""
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.startPicker();
                    }
                }

                BarButton {
                    id: captureButton

                    shown: Settings.shows("capture")
                    anchors.right: recordButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.shotOpen && shell.shotAction === "screenshot"
                    text: ""
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.startShot("screenshot");
                    }
                }

                BarButton {
                    id: recordButton

                    shown: Settings.shows("record")
                    function clock(total) {
                        const m = Math.floor(total / 60);
                        const s = total % 60;
                        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
                    }

                    anchors.right: wallpaperButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: Capture.recording ? 13 : 14
                    icon: !Capture.recording
                    active: shell.shotOpen && shell.shotAction === "record"
                    textColor: Capture.recording ? "#f7768e" : Qt.rgba(1, 1, 1, 0.55)
                    pulse: Capture.recording
                    text: Capture.recording ? "\uf111  " + clock(Capture.seconds) : ""
                    onClicked: {
                        if (Capture.recording) {
                            Capture.stopRecording();
                            return;
                        }
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.startShot("record");
                    }
                }

                BarButton {
                    id: wifiButton

                    shown: Settings.shows("wifi")
                    anchors.right: bluetoothButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: wifiPopup.visible
                    textColor: NetworkState.available && (NetworkState.active || NetworkState.wiredUp) ? "#ffffff" : Qt.rgba(1, 1, 1, 0.5)
                    text: NetworkState.icon
                    onClicked: {
                        if (wifiPopup.visible) {
                            wifiPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                            keyboardPopup.visible = false;
                            audioPopup.visible = false;
                            bluetoothPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            wifiPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: bluetoothButton

                    shown: Settings.shows("bluetooth")
                    anchors.right: audioButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: bluetoothPopup.visible
                    textColor: BluetoothState.on ? "#ffffff" : Qt.rgba(1, 1, 1, 0.5)
                    text: BluetoothState.icon
                    onClicked: {
                        if (bluetoothPopup.visible) {
                            bluetoothPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                            keyboardPopup.visible = false;
                            wifiPopup.visible = false;
                            audioPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            bluetoothPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: audioButton

                    shown: Settings.shows("audio")
                    anchors.right: dateButton.left
                    anchors.rightMargin: shown ? 14 : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: audioPopup.visible
                    textColor: Audio.muted ? "#f7768e" : "#ffffff"
                    text: Audio.icon
                    onClicked: {
                        if (audioPopup.visible) {
                            audioPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                            keyboardPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            audioPopup.visible = true;
                        }
                    }

                    // Rueda: sube o baja el volumen; clic central: silencia.
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: event => Audio.nudge(event.angleDelta.y > 0 ? 0.01 : -0.01)
                    }

                    TapHandler {
                        acceptedButtons: Qt.MiddleButton
                        onTapped: Audio.toggleMute(Audio.sink)
                    }
                }

                BarButton {
                    id: displaysButton

                    shown: Settings.shows("displays")
                    anchors.right: notesButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.displaysOpen
                    text: "󰍹"
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.powerOpen = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.displaysScreen = modelData.name;
                        shell.displaysOpen = !shell.displaysOpen;
                    }
                }

                BarButton {
                    id: notesButton

                    shown: Settings.shows("notes")
                    anchors.right: keyboardButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.notesOpen
                    text: "󰎚"
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.powerOpen = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.notesScreen = modelData.name;
                        shell.notesOpen = !shell.notesOpen;
                    }
                }

                BarButton {
                    id: keyboardButton

                    shown: Settings.shows("keyboard")
                    anchors.right: wifiButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: keyboardPopup.visible
                    text: ""
                    onClicked: {
                        if (keyboardPopup.visible) {
                            keyboardPopup.visible = false;
                        } else {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                            clockPopup.visible = false;
                            updatesPopup.visible = false;
                            statsPopup.visible = false;
                            mediaPopup.visible = false;
                            shell.powerOpen = false;
                            shell.centerOpen = false;
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            keyboardPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: wallpaperButton

                    shown: Settings.shows("wallpaper")
                    anchors.right: displaysButton.left
                    anchors.rightMargin: shown ? bar.padding : 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.wallpaperOpen
                    text: ""
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = !shell.wallpaperOpen;
                    }
                }

                BarButton {
                    id: powerButton

                    textColor: "#f7768e"

                    anchors.right: parent.right
                    anchors.rightMargin: 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.powerOpen
                    text: ""
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        shell.powerScreen = modelData.name;
                        shell.powerOpen = !shell.powerOpen;
                    }
                }

                BarButton {
                    id: settingsButton

                    anchors.right: powerButton.left
                    anchors.rightMargin: bar.padding
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: settingsWindow.visible
                    text: "\uf013"
                    onClicked: {
                        calendar.visible = false;
                        nightPopup.visible = false;
                        bitwardenPopup.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = false;
                        settingsWindow.visible = !settingsWindow.visible;
                    }
                }

                BarButton {
                    id: dateButton

                    textColor: "#7aa2f7"

                    anchors.right: settingsButton.left
                    anchors.rightMargin: bar.padding
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.cell
                    radius: bar.innerRadius
                    active: calendar.visible
                    text: Qt.formatDate(clock.date, "ddd d MMM").toLowerCase()
                    onClicked: {
                        if (calendar.visible) {
                            calendar.visible = false;
                            nightPopup.visible = false;
                            bitwardenPopup.visible = false;
                        } else {
                            panel.reset();
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            clockPopup.visible = false;
                            calendar.visible = true;
                        }
                    }
                }

                Rectangle {
                    anchors.right: dateButton.left
                    anchors.rightMargin: 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 18
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                }
                }
            }

            BarPopup {
                id: mediaPopup

                screen: modelData
                target: mediaButton
                bar: bar
                contentWidth: mediaPanel.implicitWidth
                contentHeight: mediaPanel.implicitHeight

                onVisibleChanged: Media.viewers += visible ? 1 : -1

                MediaPanel {
                    id: mediaPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: statsPopup

                screen: modelData
                target: statsButton
                bar: bar
                contentWidth: statsPanel.implicitWidth
                contentHeight: statsPanel.implicitHeight

                // Una ventana por pantalla: se cuentan los paneles abiertos.
                onVisibleChanged: Stats.viewers += visible ? 1 : -1

                StatsPanel {
                    id: statsPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: updatesPopup
                screen: modelData

                target: updatesButton
                bar: bar
                contentWidth: updatesPanel.implicitWidth
                contentHeight: updatesPanel.implicitHeight

                UpdatesPanel {
                    id: updatesPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: keyboardPopup

                screen: modelData
                target: keyboardButton
                bar: bar
                contentWidth: keyboardPanel.implicitWidth
                contentHeight: keyboardPanel.implicitHeight

                KeyboardPanel {
                    id: keyboardPanel
                    anchors.fill: parent
                    onViewRequested: id => {
                        keyboardPopup.visible = false;
                        shell.keyboardScreen = modelData.name;
                        shell.keyboardView = id;
                    }
                }
            }

            BarPopup {
                id: wifiPopup

                screen: modelData
                target: wifiButton
                bar: bar
                contentWidth: wifiPanel.implicitWidth
                contentHeight: wifiPanel.implicitHeight

                WifiPanel {
                    id: wifiPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: bitwardenPopup

                screen: modelData
                target: bitwardenButton
                bar: bar
                contentWidth: bitwardenPanel.implicitWidth
                contentHeight: bitwardenPanel.implicitHeight
                onVisibleChanged: if (visible) bitwardenPanel.show()

                BitwardenPanel {
                    id: bitwardenPanel
                    anchors.fill: parent
                    onCopied: bitwardenPopup.visible = false
                }
            }

            BarPopup {
                id: nightPopup

                screen: modelData
                target: nightButton
                bar: bar
                contentWidth: nightPanel.implicitWidth
                contentHeight: nightPanel.implicitHeight

                NightLightPanel {
                    id: nightPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: bluetoothPopup

                screen: modelData
                target: bluetoothButton
                bar: bar
                contentWidth: bluetoothPanel.implicitWidth
                contentHeight: bluetoothPanel.implicitHeight

                BluetoothPanel {
                    id: bluetoothPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: audioPopup

                screen: modelData
                target: audioButton
                bar: bar
                contentWidth: audioPanel.implicitWidth
                contentHeight: audioPanel.implicitHeight

                AudioPanel {
                    id: audioPanel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: calendar
                screen: modelData

                target: dateButton
                bar: bar
                contentWidth: panel.implicitWidth
                contentHeight: panel.implicitHeight

                CalendarPanel {
                    id: panel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: clockPopup
                screen: modelData

                target: clockButton
                bar: bar
                contentWidth: clockPanel.implicitWidth
                contentHeight: clockPanel.implicitHeight

                SystemClock {
                    enabled: clockPopup.visible
                    precision: SystemClock.Seconds
                    onDateChanged: clockPanel.refresh()
                }

                ClockPanel {
                    id: clockPanel
                    anchors.fill: parent
                }
            }
        }
    }

    PanelWindow {
        id: launcherWindow

        // En el monitor con el foco al abrir.
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        // Sigue visible mientras se repliega hacia el borde.
        visible: shell.launcherOpen || slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con el borde.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: shell.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Pegado al borde elegido en ajustes; en automático, el inferior salvo que la barra esté abajo.
        readonly property bool onBar: screen.name === Monitors.main && Settings.shownSide === (fromTop ? "top" : "bottom")
        readonly property bool fromTop: Settings.launcherFrom === "auto" ? Settings.shownSide === "bottom" : Settings.launcherFrom === "top"
        // 1 fuera de pantalla, 0 en su sitio.
        property real slide: 1

        NumberAnimation { id: slideAnim; target: launcherWindow; property: "slide" }

        Connections {
            target: shell

            function onLauncherOpenChanged() {
                if (shell.launcherOpen)
                    launcherPanel.reset();
                slideAnim.stop();
                slideAnim.to = shell.launcherOpen ? 0 : 1;
                slideAnim.duration = shell.launcherOpen ? 200 : 160;
                slideAnim.easing.type = shell.launcherOpen ? Easing.OutCubic : Easing.InCubic;
                slideAnim.start();
            }
        }

        // Un clic fuera del campo cierra.
        MouseArea {
            anchors.fill: parent
            onClicked: shell.launcherOpen = false
        }

        // Recortado a partir de la barra: si sale de su mismo borde, asoma por detrás de ella y no por delante.
        Item {
            anchors.fill: parent
            anchors.topMargin: launcherWindow.onBar && launcherWindow.fromTop ? Settings.barHeight : 0
            anchors.bottomMargin: launcherWindow.onBar && !launcherWindow.fromTop ? Settings.barHeight : 0
            clip: true

            LauncherPanel {
                id: launcherPanel

                anchors.horizontalCenter: parent.horizontalCenter
                y: launcherWindow.fromTop ? -launcherWindow.slide * height : parent.height - height + launcherWindow.slide * height
                fromTop: launcherWindow.fromTop
                onBar: launcherWindow.onBar
                onCloseRequested: shell.launcherOpen = false
                onWallpaperRequested: shell.wallpaperOpen = true
                // Sin la espera, el lanzador aún sale en la captura.
                onScreenshotRequested: shotLater.start()
                onSettingsRequested: {
                    shell.launcherOpen = false;
                    settingsWindow.visible = true;
                }
            }
        }
    }

    PanelWindow {
        id: displaysWindow

        // En el monitor de la barra donde se pulsó.
        screen: Quickshell.screens.find(s => s.name === shell.displaysScreen) ?? Quickshell.screens[0]
        visible: shell.displaysOpen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: if (visible) displaysPanel.open()

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: shell.displaysOpen = false

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.4)
            }

            MouseArea {
                anchors.fill: parent
                onClicked: shell.displaysOpen = false
            }

            // Absorbe el clic para que no llegue al fondo y cierre el panel; va fuera porque el contenido del panel es una columna.
            MouseArea {
                anchors.fill: displaysPanel
            }

            DisplaysPanel {
                id: displaysPanel

                anchors.centerIn: parent
            }
        }
    }

    PanelWindow {
        id: notesWindow

        // En el monitor de la barra donde se pulsó.
        screen: Quickshell.screens.find(s => s.name === shell.notesScreen) ?? Quickshell.screens[0]
        visible: shell.notesOpen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: {
            if (visible)
                notesPanel.show();
            else
                notesPanel.flush();
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: shell.notesOpen = false

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.4)
            }

            MouseArea {
                anchors.fill: parent
                onClicked: shell.notesOpen = false
            }

            NotesPanel {
                id: notesPanel

                anchors.centerIn: parent

                // Absorbe el clic para que no llegue al fondo y cierre el panel.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                }
            }
        }
    }

    PanelWindow {
        id: powerWindow

        // En el monitor de la barra donde se pulsó.
        screen: Quickshell.screens.find(s => s.name === shell.powerScreen) ?? Quickshell.screens[0]
        // Sigue visible mientras se repliega hacia el borde.
        visible: shell.powerOpen || slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con el borde.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: shell.powerOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Sale por el lado contrario a la barra, salvo que se elija otro en ajustes.
        readonly property string from: Settings.powerFrom === "auto" ? Settings.opposite(Settings.shownSide) : Settings.powerFrom
        readonly property bool onBar: screen.name === Monitors.main && Settings.shownSide === from
        // 1 fuera de pantalla, 0 en su sitio.
        property real slide: 1

        NumberAnimation { id: powerSlide; target: powerWindow; property: "slide" }

        Connections {
            target: shell

            function onPowerOpenChanged() {
                powerSlide.stop();
                powerSlide.to = shell.powerOpen ? 0 : 1;
                powerSlide.duration = shell.powerOpen ? 200 : 160;
                powerSlide.easing.type = shell.powerOpen ? Easing.OutCubic : Easing.InCubic;
                powerSlide.start();
            }
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: shell.powerOpen = false
            Keys.forwardTo: [powerPanel]

            MouseArea {
                anchors.fill: parent
                onClicked: shell.powerOpen = false
            }

            // Recortado a partir de la barra: si sale de su mismo borde, asoma por detrás de ella y no por delante.
            Item {
                anchors.fill: parent
                anchors.topMargin: powerWindow.onBar && powerWindow.from === "top" ? Settings.barHeight : 0
                anchors.bottomMargin: powerWindow.onBar && powerWindow.from === "bottom" ? Settings.barHeight : 0
                anchors.leftMargin: powerWindow.onBar && powerWindow.from === "left" ? Settings.barHeight : 0
                anchors.rightMargin: powerWindow.onBar && powerWindow.from === "right" ? Settings.barHeight : 0
                clip: true

                PowerPanel {
                    id: powerPanel

                    readonly property real away: powerWindow.slide
                    from: powerWindow.from
                    onBar: powerWindow.onBar
                    x: powerWindow.from === "left" ? -away * width
                        : powerWindow.from === "right" ? parent.width - width + away * width
                        : Math.round((parent.width - width) / 2)
                    y: powerWindow.from === "top" ? -away * height
                        : powerWindow.from === "bottom" ? parent.height - height + away * height
                        : Math.round((parent.height - height) / 2)
                    onDone: shell.powerOpen = false
                }
            }
        }
    }

    // Visualizador de audio: asoma solo mientras suena algo y se repliega en el silencio.
    PanelWindow {
        id: visualizerWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con el borde.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        // Solo informa: los clics pasan a lo que haya debajo.
        mask: Region {}

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // En automático, el borde inferior salvo que la barra esté abajo.
        readonly property bool fromTop: Settings.visualizerFrom === "auto" ? Settings.shownSide === "bottom" : Settings.visualizerFrom === "top"
        readonly property bool onBar: screen.name === Monitors.main && Settings.shownSide === (fromTop ? "top" : "bottom")
        readonly property bool shown: Cava.sound && Settings.visualizerFrom !== "off"
        // Borde de cada costado del hueco: el aro, o la barra si está ahí.
        readonly property bool barLeft: screen.name === Monitors.main && Settings.shownSide === "left"
        readonly property bool barRight: screen.name === Monitors.main && Settings.shownSide === "right"
        readonly property real leftEdge: barLeft ? Settings.barHeight : Settings.frame
        readonly property real rightEdge: barRight ? Settings.barHeight : Settings.frame
        // 1 fuera de pantalla, 0 en su sitio.
        property real slide: 1

        onShownChanged: {
            visualizerSlide.stop();
            visualizerSlide.to = shown ? 0 : 1;
            visualizerSlide.duration = shown ? 200 : 160;
            visualizerSlide.easing.type = shown ? Easing.OutCubic : Easing.InCubic;
            visualizerSlide.start();
        }

        NumberAnimation { id: visualizerSlide; target: visualizerWindow; property: "slide" }

        // Recortado a partir de la barra: si sale de su mismo borde, asoma por detrás de ella y no por delante.
        Item {
            anchors.fill: parent
            anchors.topMargin: visualizerWindow.onBar && visualizerWindow.fromTop ? Settings.barHeight : 0
            anchors.bottomMargin: visualizerWindow.onBar && !visualizerWindow.fromTop ? Settings.barHeight : 0
            clip: true

            VisualizerPanel {
                // De esquina a esquina de la pantalla, por encima del aro; solo la barra, si está en un costado, la limita.
                startRing: visualizerWindow.barLeft ? 0 : Settings.frame
                endRing: visualizerWindow.barRight ? 0 : Settings.frame
                x: visualizerWindow.barLeft ? Settings.barHeight : 0
                width: parent.width - (visualizerWindow.barLeft ? Settings.barHeight : 0) - (visualizerWindow.barRight ? Settings.barHeight : 0)
                atTop: visualizerWindow.fromTop
                y: visualizerWindow.fromTop ? -visualizerWindow.slide * height : parent.height - height + visualizerWindow.slide * height
            }
        }
    }

    // Indicador de volumen: asoma al cambiar el volumen y se repliega solo.
    PanelWindow {
        id: volumeWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con el borde.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        // Solo informa: los clics pasan a lo que haya debajo.
        mask: Region {}

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        readonly property string from: Settings.volumeFrom === "auto" ? Settings.opposite(Settings.shownSide) : Settings.volumeFrom
        readonly property bool onBar: screen.name === Monitors.main && Settings.shownSide === from
        property bool shown: false
        // 1 fuera de pantalla, 0 en su sitio.
        property real slide: 1

        onShownChanged: {
            volumeSlide.stop();
            volumeSlide.to = shown ? 0 : 1;
            volumeSlide.duration = shown ? 200 : 160;
            volumeSlide.easing.type = shown ? Easing.OutCubic : Easing.InCubic;
            volumeSlide.start();
        }

        NumberAnimation { id: volumeSlide; target: volumeWindow; property: "slide" }

        Timer {
            id: volumeHide

            interval: 1500
            onTriggered: volumeWindow.shown = false
        }

        Connections {
            target: Audio

            function onAdjusted() {
                volumeWindow.shown = true;
                volumeHide.restart();
            }
        }

        // Recortado a partir de la barra: si sale de su mismo borde, asoma por detrás de ella y no por delante.
        Item {
            anchors.fill: parent
            anchors.topMargin: volumeWindow.onBar && volumeWindow.from === "top" ? Settings.barHeight : 0
            anchors.bottomMargin: volumeWindow.onBar && volumeWindow.from === "bottom" ? Settings.barHeight : 0
            anchors.leftMargin: volumeWindow.onBar && volumeWindow.from === "left" ? Settings.barHeight : 0
            anchors.rightMargin: volumeWindow.onBar && volumeWindow.from === "right" ? Settings.barHeight : 0
            clip: true

            VolumePanel {
                readonly property real away: volumeWindow.slide
                from: volumeWindow.from
                onBar: volumeWindow.onBar
                x: volumeWindow.from === "left" ? -away * width
                    : volumeWindow.from === "right" ? parent.width - width + away * width
                    : Math.round((parent.width - width) / 2)
                y: volumeWindow.from === "top" ? -away * height
                    : volumeWindow.from === "bottom" ? parent.height - height + away * height
                    : Math.round((parent.height - height) / 2)
            }
        }
    }

    PanelWindow {
        id: wallpaperWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        // Sigue visible mientras se repliega hacia el borde.
        visible: shell.wallpaperOpen || slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con el borde.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: shell.wallpaperOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Pegado al borde elegido en ajustes; en automático, el inferior salvo que la barra esté abajo.
        readonly property bool fromTop: Settings.wallpaperFrom === "auto" ? Settings.shownSide === "bottom" : Settings.wallpaperFrom === "top"
        readonly property bool onBar: screen.name === Monitors.main && Settings.shownSide === (fromTop ? "top" : "bottom")
        // Borde de cada costado del hueco: el aro, o la barra si está ahí.
        readonly property bool barLeft: screen.name === Monitors.main && Settings.shownSide === "left"
        readonly property bool barRight: screen.name === Monitors.main && Settings.shownSide === "right"
        readonly property real leftEdge: barLeft ? Settings.barHeight : Settings.frame
        readonly property real rightEdge: barRight ? Settings.barHeight : Settings.frame
        // 1 fuera de pantalla, 0 en su sitio.
        property real slide: 1

        NumberAnimation { id: wallpaperSlide; target: wallpaperWindow; property: "slide" }

        Connections {
            target: shell

            function onWallpaperOpenChanged() {
                if (shell.wallpaperOpen)
                    carousel.reset();
                wallpaperSlide.stop();
                wallpaperSlide.to = shell.wallpaperOpen ? 0 : 1;
                wallpaperSlide.duration = shell.wallpaperOpen ? 200 : 160;
                wallpaperSlide.easing.type = shell.wallpaperOpen ? Easing.OutCubic : Easing.InCubic;
                wallpaperSlide.start();
            }
        }

        // Un clic fuera del panel cierra.
        MouseArea {
            anchors.fill: parent
            onClicked: shell.wallpaperOpen = false
        }

        // Recortado a partir de la barra: si sale de su mismo borde, asoma por detrás de ella y no por delante.
        Item {
            anchors.fill: parent
            anchors.topMargin: wallpaperWindow.onBar && wallpaperWindow.fromTop ? Settings.barHeight : 0
            anchors.bottomMargin: wallpaperWindow.onBar && !wallpaperWindow.fromTop ? Settings.barHeight : 0
            clip: true

            EdgePanel {
                id: wallpaperPanel

                // Ocupa todo el largo, de un costado al otro (el panel incluye su aro).
                flushStart: true
                flushEnd: true
                startRing: wallpaperWindow.barLeft ? 0 : Settings.frame
                endRing: wallpaperWindow.barRight ? 0 : Settings.frame
                x: wallpaperWindow.leftEdge - startRing
                y: wallpaperWindow.fromTop ? -wallpaperWindow.slide * height : parent.height - height + wallpaperWindow.slide * height
                side: wallpaperWindow.fromTop ? "top" : "bottom"
                contentWidth: parent.width - wallpaperWindow.leftEdge - wallpaperWindow.rightEdge + startRing + endRing - startPad - startExtra - endPad - endExtra
                contentHeight: carousel.wantedHeight

                WallpaperCarousel {
                    id: carousel

                    anchors.fill: parent
                    onCloseRequested: shell.wallpaperOpen = false
                }
            }
        }
    }

    PanelWindow {
        id: polkitWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: polkitAgent.isActive && polkitAgent.flow !== null
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Loader {
            id: dialogLoader

            anchors.fill: parent
            active: polkitWindow.visible
            sourceComponent: PolkitDialog {
                flow: polkitAgent.flow
            }
        }
    }

    PanelWindow {
        id: pickerWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: shell.pickerOpen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Loader {
            anchors.fill: parent
            focus: true
            active: pickerWindow.visible
            sourceComponent: ColorPicker {
                source: shell.pickerFile
                onCloseRequested: shell.pickerOpen = false
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: shotWindow

            required property var modelData
            screen: modelData
            visible: shell.shotOpen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: shell.shotScreen === modelData.name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Loader {
                anchors.fill: parent
                focus: true
                active: shotWindow.visible
                sourceComponent: ScreenshotOverlay {
                    source: shell.shotFile(shotWindow.modelData.name)
                    windows: shell.shotWindows
                    origin: Qt.point(shotWindow.modelData.x, shotWindow.modelData.y)
                    mode: shell.shotMode
                    recording: shell.shotAction === "record"
                    withAudio: Capture.withAudio
                    onAudioToggled: Capture.withAudio = !Capture.withAudio
                    showToolbar: shell.shotScreen === shotWindow.modelData.name
                    hasBar: shotWindow.modelData.name === Monitors.main
                    dragActive: shell.shotDragging
                    dragRect: shell.shotRect
                    dragCursor: shell.shotCursor
                    onModeRequested: id => {
                        shell.shotDragging = false;
                        shell.shotMode = id;
                    }
                    onDragStarted: p => {
                        shell.shotPress = p;
                        shell.shotCursor = p;
                        shell.shotDragging = true;
                    }
                    onPointerEntered: shell.shotScreen = shotWindow.modelData.name
                    onDragMoved: p => shell.shotCursor = p
                    onDragFinished: {
                        // Se copia antes de soltar: la selección se recalcula al terminar el arrastre.
                        const r = shell.shotRect;
                        shell.shotDragging = false;
                        if (r.width < 2 || r.height < 2)
                            return;
                        shell.shotOpen = false;
                        shell.shotDone(`${Math.round(r.x)},${Math.round(r.y)} ${Math.round(r.width)}x${Math.round(r.height)}`);
                    }
                    onCloseRequested: shell.shotOpen = false
                    onCaptured: geometry => {
                        shell.shotOpen = false;
                        shell.shotDone(geometry);
                    }
                }
            }
        }
    }

    // Marco rojo alrededor de lo que se graba. Va por fuera del área: wf-recorder no lo captura.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: frameWindow

            required property var modelData
            readonly property rect zone: Capture.area
            readonly property int thickness: 3
            readonly property bool fullScreen: zone.x === modelData.x && zone.y === modelData.y && zone.width === modelData.width && zone.height === modelData.height

            screen: modelData
            visible: Capture.recording && zone.width > 0 && !fullScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                x: frameWindow.zone.x - frameWindow.modelData.x - frameWindow.thickness
                y: frameWindow.zone.y - frameWindow.modelData.y - frameWindow.thickness
                width: frameWindow.zone.width + frameWindow.thickness * 2
                height: frameWindow.zone.height + frameWindow.thickness * 2
                color: "transparent"
                border.width: frameWindow.thickness
                border.color: "#f7768e"
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: Monitors.pending
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            implicitWidth: confirm.implicitWidth
            implicitHeight: confirm.implicitHeight

            anchors {
                top: true
            }
            margins {
                top: Settings.inset("top")
            }

            DisplaysConfirm {
                id: confirm

                anchors.fill: parent
            }
        }
    }

    PanelWindow {
        id: notificationWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        // Sigue visible mientras se repliega hacia el borde.
        visible: slide < 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // Hyprland no debe animar estas ventanas: se deslizan solas y su fundido rompe la fusión con el borde.
        WlrLayershell.namespace: "quickshell-edge"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        // Pantalla completa, pero solo la pila recibe clics.
        mask: Region { item: notificationStack }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        readonly property bool has: notifications.trackedNotifications.values.length > 0 && !shell.centerOpen
        readonly property bool fromTop: Settings.notificationsFrom === "top"
        readonly property bool onBar: screen.name === Monitors.main && Settings.shownSide === Settings.notificationsFrom
        // Borde de cada costado del hueco: el aro, o la barra si está ahí.
        readonly property real leftEdge: screen.name === Monitors.main && Settings.shownSide === "left" ? Settings.barHeight : Settings.frame
        readonly property real rightEdge: screen.name === Monitors.main && Settings.shownSide === "right" ? Settings.barHeight : Settings.frame
        readonly property string align: Settings.notificationsAlign
        // Aro del costado al que se pega: cero si ahí está la barra.
        readonly property real startRing: screen.name === Monitors.main && Settings.shownSide === "left" ? 0 : Settings.frame
        readonly property real endRing: screen.name === Monitors.main && Settings.shownSide === "right" ? 0 : Settings.frame
        // 1 fuera de pantalla, 0 en su sitio.
        property real slide: 1

        onHasChanged: {
            notificationSlide.stop();
            notificationSlide.to = has ? 0 : 1;
            notificationSlide.duration = has ? 200 : 160;
            notificationSlide.easing.type = has ? Easing.OutCubic : Easing.InCubic;
            notificationSlide.start();
        }

        NumberAnimation { id: notificationSlide; target: notificationWindow; property: "slide" }

        // Recortado a partir de la barra: si sale de su mismo borde, asoma por detrás de ella y no por delante.
        Item {
            anchors.fill: parent
            anchors.topMargin: notificationWindow.onBar && notificationWindow.fromTop ? Settings.barHeight : 0
            anchors.bottomMargin: notificationWindow.onBar && !notificationWindow.fromTop ? Settings.barHeight : 0
            clip: true

            NotificationStack {
                id: notificationStack

                model: notifications.trackedNotifications
                from: Settings.notificationsFrom
                onBar: notificationWindow.onBar
                flushStart: notificationWindow.align === "left"
                flushEnd: notificationWindow.align === "right"
                sideRing: flushStart ? notificationWindow.startRing : notificationWindow.endRing
                x: {
                    // Contra el marco: el panel incluye su aro.
                    const left = notificationWindow.leftEdge - notificationWindow.startRing;
                    const right = parent.width - notificationWindow.rightEdge + notificationWindow.endRing - width;
                    return flushStart ? left : flushEnd ? right
                        : Math.round((notificationWindow.leftEdge + parent.width - notificationWindow.rightEdge - width) / 2);
                }
                y: notificationWindow.fromTop ? -notificationWindow.slide * height : parent.height - height + notificationWindow.slide * height
            }
        }
    }

    PanelWindow {
        id: keyboardWindow

        screen: Quickshell.screens.find(s => s.name === shell.keyboardScreen) ?? Quickshell.screens[0]
        visible: shell.keyboardView !== ""
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: shell.keyboardView = ""

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.4)
            }

            MouseArea {
                anchors.fill: parent
                onClicked: shell.keyboardView = ""
            }

            // Un clic dentro no cierra; va fuera porque el contenido de la vista es una columna.
            MouseArea {
                anchors.fill: keyboardViewPanel
            }

            KeyboardView {
                id: keyboardViewPanel

                anchors.centerIn: parent
                layoutId: shell.keyboardView === "" ? "engrammer" : shell.keyboardView
            }
        }
    }

    // Centro de notificaciones: entra deslizándose desde el borde derecho.
    Variants {
        model: Quickshell.screens

    PanelWindow {
        id: centerWindow

        required property var modelData
        readonly property bool mine: shell.centerOpen && shell.centerScreen === modelData.name

        readonly property int panelWidth: 380
        // Mientras el panel está fuera, la ventana no capta clics.
        readonly property bool active: mine || centerPanel.x < screen.width

        screen: modelData
        // Siempre mapeada (sin clics cuando está inactiva): así el deslizado empieza al instante.
        visible: true
        mask: active ? null : emptyMask

        Region {
            id: emptyMask
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: mine ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: shell.centerOpen = false

            MouseArea {
                anchors.fill: parent
                enabled: centerWindow.mine
                acceptedButtons: Qt.AllButtons
                onClicked: shell.centerOpen = false
            }

            NotificationCenter {
                id: centerPanel

                width: centerWindow.panelWidth
                // Bajo la barra, con los mismos márgenes de Hyprland.
                y: Settings.inset("top")
                height: centerWindow.screen.height - y - Settings.inset("bottom")
                x: centerWindow.mine ? centerWindow.screen.width - width - Settings.inset("right") : centerWindow.screen.width + 10
                opacity: centerWindow.mine ? 1 : 0

                Behavior on x {
                    NumberAnimation {
                        duration: centerWindow.mine ? 220 : 180
                        easing.type: centerWindow.mine ? Easing.OutCubic : Easing.InCubic
                    }
                }

                Behavior on opacity {
                    NumberAnimation { duration: 140 }
                }

                // Un clic dentro del panel no llega al fondo.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    acceptedButtons: Qt.AllButtons
                }
            }
        }
    }
    }
}
