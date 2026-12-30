import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import qs.components
import qs.services

PanelFrame {
    id: root

    readonly property var player: Media.player

    function clock(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        const m = Math.floor(s / 60);
        const h = Math.floor(m / 60);
        const two = n => String(n).padStart(2, "0");
        return h > 0 ? `${h}:${two(m % 60)}:${two(s % 60)}` : `${m}:${two(s % 60)}`;
    }

    component Ctl: Item {
        id: ctl

        property string glyph
        property bool on: true
        property bool lit: false
        property int size: 18

        signal tapped

        width: 40
        height: 34
        opacity: on ? 1 : 0.3

        MonoText {
            anchors.centerIn: parent
            text: ctl.glyph
            font.pixelSize: ctl.size
            color: ctl.lit || (hover.hovered && ctl.on) ? "#7aa2f7" : "#ffffff"
        }

        HoverHandler { id: hover; cursorShape: ctl.on ? Qt.PointingHandCursor : Qt.ArrowCursor }
        TapHandler { enabled: ctl.on; onTapped: ctl.tapped() }
    }

    MonoText {
        visible: !root.player
        width: parent.width
        topPadding: 22
        bottomPadding: 22
        horizontalAlignment: Text.AlignHCenter
        text: "nada en reproducción"
        color: Qt.rgba(1, 1, 1, 0.45)
    }

    Item {
        visible: root.player !== null
        width: parent.width
        height: visible ? 80 : 0

        Item {
            id: art

            x: 16
            y: 16
            width: 60
            height: 60

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Qt.rgba(1, 1, 1, 0.08)

                MonoText {
                    anchors.centerIn: parent
                    text: "\udb81\udf5a"
                    font.pixelSize: 22
                    color: Qt.rgba(1, 1, 1, 0.3)
                }
            }

            Image {
                id: cover

                anchors.fill: parent
                visible: status === Image.Ready
                source: root.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(120, 120)
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: coverMask
                }
            }

            Rectangle {
                id: coverMask

                anchors.fill: parent
                radius: 4
                visible: false
                layer.enabled: true
            }
        }

        Column {
            anchors.left: art.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: art.verticalCenter
            spacing: 4

            MonoText {
                width: parent.width
                text: root.player?.trackTitle || "sin título"
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
            }

            MonoText {
                width: parent.width
                text: root.player?.trackArtist ?? ""
                visible: text !== ""
                color: Qt.rgba(1, 1, 1, 0.7)
                elide: Text.ElideRight
            }

            MonoText {
                width: parent.width
                text: root.player?.trackAlbum ?? ""
                visible: text !== ""
                color: Qt.rgba(1, 1, 1, 0.45)
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }

    Item {
        visible: root.player !== null && (root.player?.lengthSupported ?? false) && (root.player?.length ?? 0) > 0
        width: parent.width
        height: visible ? 26 : 0

        MonoText {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: root.clock(root.player?.position ?? 0)
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }

        VolumeSlider {
            x: 62
            width: parent.width - 124
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.player?.canSeek ?? false
            value: (root.player?.length ?? 0) > 0 ? Math.min(1, (root.player?.position ?? 0) / root.player.length) : 0
            onMoved: v => {
                if (root.player) {
                    root.player.position = v * root.player.length;
                }
            }
        }

        MonoText {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: root.clock(root.player?.length ?? 0)
            color: Qt.rgba(1, 1, 1, 0.45)
            font.pixelSize: 10
        }
    }

    Row {
        visible: root.player !== null
        anchors.horizontalCenter: parent.horizontalCenter
        height: visible ? 34 : 0
        spacing: 4

        Ctl {
            glyph: "\udb81\udc9f"
            size: 14
            on: root.player?.shuffleSupported ?? false
            lit: root.player?.shuffle ?? false
            onTapped: root.player.shuffle = !root.player.shuffle
        }

        Ctl {
            glyph: "\udb81\udcae"
            on: root.player?.canGoPrevious ?? false
            onTapped: root.player.previous()
        }

        Ctl {
            glyph: root.player?.isPlaying ? "\udb80\udfe4" : "\udb81\udc0a"
            size: 26
            width: 52
            on: root.player?.canTogglePlaying ?? false
            onTapped: root.player.togglePlaying()
        }

        Ctl {
            glyph: "\udb81\udcad"
            on: root.player?.canGoNext ?? false
            onTapped: root.player.next()
        }

        Ctl {
            glyph: root.player?.loopState === MprisLoopState.Track ? "\udb81\udc58" : "\udb81\udc56"
            size: 14
            on: root.player?.loopSupported ?? false
            lit: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
            onTapped: {
                const s = root.player.loopState;
                root.player.loopState = s === MprisLoopState.None ? MprisLoopState.Playlist : s === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
            }
        }
    }

    // Con varios reproductores abiertos, para elegir cuál controlar.
    Item {
        visible: Media.players.length > 1
        width: parent.width
        height: visible ? 40 : 0

        Sep { width: parent.width }

        Row {
            x: 16
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            spacing: 14

            Repeater {
                model: Media.players

                MonoText {
                    id: chip

                    required property var modelData

                    text: modelData.identity
                    font.pixelSize: 11
                    color: modelData === root.player ? "#7aa2f7" : chipHover.hovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)

                    HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Media.choose(chip.modelData) }
                }
            }
        }
    }

    Item { width: 1; height: 4 }
}
