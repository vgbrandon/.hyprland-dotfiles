pragma Singleton

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool on: adapter?.enabled === true
    readonly property var devices: Bluetooth.devices?.values ?? []

    readonly property var paired: devices.filter(d => d.paired).sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
    readonly property var connected: paired.filter(d => d.connected)
    // BlueZ usa la dirección como nombre mientras no conoce el del dispositivo: no sirve para elegirlo.
    readonly property var nearby: devices.filter(d => !d.paired && !/^([0-9a-f]{2}[-:]){5}[0-9a-f]{2}$/i.test(d.name)).slice(0, 8)

    // Buscar gasta batería: solo mientras hay un panel mirando.
    property bool scanning: false
    // Dispositivo recién emparejado al que hay que conectar en cuanto BlueZ confirme el emparejamiento.
    property string wanted: ""

    readonly property string icon: !available || !on ? "󰂲" : connected.length > 0 ? "󰂱" : "󰂯"

    function glyph(device) {
        const icon = device.icon ?? "";
        if (icon.includes("headset") || icon.includes("headphones"))
            return "󰋋";
        if (icon.includes("keyboard"))
            return "󰌌";
        if (icon.includes("mouse"))
            return "󰍽";
        if (icon.includes("gaming") || icon.includes("joystick"))
            return "󰊴";
        if (icon.includes("speaker") || icon.includes("audio"))
            return "󰓃";
        if (icon.includes("phone"))
            return "󰏲";
        if (icon.includes("computer"))
            return "󰟀";
        return "󰂯";
    }

    // La batería llega en 0..1.
    function percent(device) {
        return Math.round(device.battery * 100);
    }

    function setOn(value) {
        if (adapter)
            adapter.enabled = value;
    }

    function pairAndConnect(device) {
        wanted = device.address;
        device.pair();
    }

    Binding {
        target: root.adapter
        property: "discovering"
        value: root.scanning && root.on
        when: root.adapter !== null
    }

    Instantiator {
        model: root.devices

        delegate: Connections {
            required property var modelData

            target: modelData

            function onPairedChanged() {
                if (modelData.paired && root.wanted === modelData.address) {
                    root.wanted = "";
                    modelData.connect();
                }
            }
        }
    }
}
