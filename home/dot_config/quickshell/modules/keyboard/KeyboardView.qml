import QtQuick
import qs.services

Rectangle {
    id: root

    required property string layoutId

    signal closeRequested

    readonly property int padding: 18
    readonly property var layout: Keyboard.layouts.find(l => l.id === layoutId) ?? Keyboard.layouts[0]
    readonly property bool current: Keyboard.current.id === layoutId

    implicitWidth: map.implicitWidth + padding * 2
    implicitHeight: map.y + map.implicitHeight + padding
    radius: HyprGaps.rounding
    color: "#1a1b26"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    Text {
        id: title

        x: root.padding + 4
        y: root.padding + 4
        text: root.layout.label
        color: "#ffffff"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 16
        font.bold: true
    }

    Text {
        anchors.left: title.right
        anchors.leftMargin: 12
        anchors.baseline: title.baseline
        visible: root.layoutId !== "us"
        text: "Las teclas azules cambian respecto a US"
        color: Qt.rgba(1, 1, 1, 0.4)
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
    }

    KeyboardMap {
        id: map

        x: root.padding
        y: title.y + title.height + 18
        layoutId: root.layoutId
    }
}
