pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    // Sin NetworkManager el módulo no ve ningún dispositivo.
    readonly property bool available: Networking.backend === NetworkBackendType.NetworkManager === true
    readonly property var devices: Networking.devices?.values ?? []
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled === true
    readonly property bool wiredUp: wired?.connected === true

    readonly property var networks: (wifi?.networks?.values ?? []).filter(n => n.name !== "").sort((a, b) => b.connected - a.connected || b.signalStrength - a.signalStrength)
    readonly property var active: networks.find(n => n.connected) ?? null

    // Buscar redes gasta batería: solo mientras hay un panel mirando.
    property bool scanning: false

    readonly property string icon: {
        if (!available || !wifi)
            return wiredUp ? "󰈀" : "󰤮";
        if (!wifiOn)
            return wiredUp ? "󰈀" : "󰤮";
        if (active)
            return signalIcon(active.signalStrength);
        return wiredUp ? "󰈀" : "󰤭";
    }

    function signalIcon(strength) {
        return ["󰤟", "󰤢", "󰤥", "󰤨"][Math.min(3, Math.floor(strength * 4))];
    }

    function setWifi(on) {
        Networking.wifiEnabled = on;
    }

    Binding {
        target: root.wifi
        property: "scannerEnabled"
        value: root.scanning && root.wifiOn
        when: root.wifi !== null
    }
}
