import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.components
import qs.modules.calendar
import qs.modules.clock
import qs.modules.launcher
import qs.modules.polkit
import qs.modules.wallpaper
import qs.services

ShellRoot {
    id: shell

    property bool launcherOpen: false
    property bool wallpaperOpen: false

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

    PolkitAgent {
        id: polkitAgent
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }
            margins {
                top: HyprGaps.top
                left: HyprGaps.left
                right: HyprGaps.right
            }
            implicitHeight: 32
            color: "transparent"

            Rectangle {
                id: bar

                readonly property int padding: 4
                // Radio concéntrico con el de la barra.
                readonly property int innerRadius: Math.max(0, radius - padding)

                anchors.fill: parent
                radius: HyprGaps.rounding
                color: "#1a1b26"

                BarButton {
                    id: logoButton

                    anchors.left: parent.left
                    anchors.leftMargin: bar.padding
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.height - bar.padding * 2
                    radius: bar.innerRadius
                    fontSize: 16
                    icon: true
                    active: shell.launcherOpen
                    onClicked: {
                        calendar.visible = false;
                        clockPopup.visible = false;
                        shell.wallpaperOpen = false;
                        shell.launcherOpen = !shell.launcherOpen;
                    }
                    text: ""
                }

                BarButton {
                    id: clockButton

                    anchors.centerIn: parent
                    implicitHeight: bar.height - bar.padding * 2
                    radius: bar.innerRadius
                    active: clockPopup.visible
                    text: Qt.formatTime(clock.date, "HH:mm")
                    onClicked: {
                        if (clockPopup.visible) {
                            clockPopup.visible = false;
                        } else {
                            clockPanel.refresh();
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            calendar.visible = false;
                            clockPopup.visible = true;
                        }
                    }
                }

                BarButton {
                    id: wallpaperButton

                    anchors.right: dateButton.left
                    anchors.rightMargin: bar.padding
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.height - bar.padding * 2
                    radius: bar.innerRadius
                    fontSize: 14
                    icon: true
                    active: shell.wallpaperOpen
                    text: ""
                    onClicked: {
                        calendar.visible = false;
                        clockPopup.visible = false;
                        shell.launcherOpen = false;
                        shell.wallpaperOpen = !shell.wallpaperOpen;
                    }
                }

                BarButton {
                    id: dateButton

                    anchors.right: parent.right
                    anchors.rightMargin: bar.padding
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: bar.height - bar.padding * 2
                    radius: bar.innerRadius
                    active: calendar.visible
                    text: Qt.formatDate(clock.date, "ddd d MMM")
                    onClicked: {
                        if (calendar.visible) {
                            calendar.visible = false;
                        } else {
                            panel.reset();
                            shell.launcherOpen = false;
                            shell.wallpaperOpen = false;
                            clockPopup.visible = false;
                            calendar.visible = true;
                        }
                    }
                }
            }

            BarPopup {
                id: calendar

                target: dateButton
                bar: bar
                implicitWidth: panel.implicitWidth
                implicitHeight: panel.implicitHeight

                CalendarPanel {
                    id: panel
                    anchors.fill: parent
                }
            }

            BarPopup {
                id: clockPopup

                target: clockButton
                bar: bar
                implicitWidth: clockPanel.implicitWidth
                implicitHeight: clockPanel.implicitHeight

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
        visible: shell.launcherOpen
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

        onVisibleChanged: if (visible) launcherPanel.reset()

        // Un clic fuera del campo cierra.
        MouseArea {
            anchors.fill: parent
            onClicked: shell.launcherOpen = false
        }

        LauncherPanel {
            id: launcherPanel

            anchors.centerIn: parent
            onCloseRequested: shell.launcherOpen = false
            onWallpaperRequested: shell.wallpaperOpen = true
        }
    }

    PanelWindow {
        id: wallpaperWindow

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: shell.wallpaperOpen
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

        onVisibleChanged: if (visible) carousel.reset()

        WallpaperCarousel {
            id: carousel

            anchors.fill: parent
            onCloseRequested: shell.wallpaperOpen = false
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
}
