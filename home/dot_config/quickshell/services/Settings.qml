pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Ajustes del usuario en ~/.local/state/quickshell/settings.json (fuera de chezmoi: los escribe la ventana de ajustes).
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.local/state/quickshell"

    property int barHeight: 34
    // Grosor del marco que rodea las ventanas; menor que gaps_out de Hyprland: la diferencia es el espacio entre el marco y las ventanas.
    property int frame: 8
    // Lado de la pantalla principal donde va la barra: top, bottom, left o right.
    property string barSide: "top"
    // Lado que está dibujando la barra: va por detrás de barSide mientras dura la animación de cambio.
    property string shownSide: "top"
    property bool ready: false
    // 0 con la barra a la vista, 1 escondida en su borde (animación de cambio de lado).
    property real barHidden: 0
    // La barra deja de reservar espacio (las ventanas ocupan su sitio); barHidden solo anima cómo se va.
    property bool barAway: false
    // Velocidad de los resortes del marco (1 = normal); no se guarda.
    property real motion: 1
    // Borde por el que sale el lanzador: auto es el opuesto a la barra si está abajo, y abajo en los demás casos.
    property string launcherFrom: "auto"
    property string wallpaperFrom: "auto"
    property string visualizerFrom: "auto"
    property string visualizerStyle: "wave"
    // Borde por el que sale el menú de energía: auto es el contrario a la barra.
    property string powerFrom: "auto"
    // Borde por el que sale el indicador de volumen: auto es el contrario a la barra.
    property string volumeFrom: "auto"
    property string notificationsFrom: "top"
    property string notificationsAlign: "right"
    readonly property bool vertical: shownSide === "left" || shownSide === "right"
    // En vertical la barra se dibuja girada 90°; los iconos se contragiran para seguir derechos.
    readonly property real iconRotation: vertical ? -90 : 0
    // Botones de la barra ocultos, por id.
    property var hidden: []
    property bool use24h: true
    property var zones: ["mexico", "argentina", "india"]

    readonly property var buttons: [
        { id: "wallpaper", glyph: "󰸉", name: "fondos" },
        { id: "displays", glyph: "󰍹", name: "pantallas" },
        { id: "notes", glyph: "󰎞", name: "notas" },
        { id: "keyboard", glyph: "󰌌", name: "teclado" },
        { id: "wifi", glyph: "󰖩", name: "wifi" },
        { id: "bluetooth", glyph: "󰂯", name: "bluetooth" },
        { id: "audio", glyph: "󰕾", name: "volumen" },
        { id: "record", glyph: "󰑊", name: "grabar" },
        { id: "capture", glyph: "󰄀", name: "captura" },
        { id: "color", glyph: "󰈊", name: "selector de color" },
        { id: "media", glyph: "\udb81\udf5a", name: "reproductor" },
        { id: "stats", glyph: "\udb80\udf5b", name: "sistema" },
        { id: "updates", glyph: "󰚰", name: "actualizaciones" },
        { id: "bell", glyph: "󰂚", name: "notificaciones" },
        { id: "night", glyph: "󰖔", name: "luz nocturna" },
        { id: "bitwarden", glyph: "󰌋", name: "bitwarden" }
    ]

    readonly property var cities: [
        { id: "lima", name: "lima", tz: "America/Lima" },
        { id: "bogota", name: "bogotá", tz: "America/Bogota" },
        { id: "mexico", name: "méxico", tz: "America/Mexico_City" },
        { id: "argentina", name: "argentina", tz: "America/Argentina/Buenos_Aires" },
        { id: "saopaulo", name: "são paulo", tz: "America/Sao_Paulo" },
        { id: "newyork", name: "nueva york", tz: "America/New_York" },
        { id: "losangeles", name: "los ángeles", tz: "America/Los_Angeles" },
        { id: "madrid", name: "madrid", tz: "Europe/Madrid" },
        { id: "london", name: "londres", tz: "Europe/London" },
        { id: "berlin", name: "berlín", tz: "Europe/Berlin" },
        { id: "india", name: "india", tz: "Asia/Kolkata" },
        { id: "tokyo", name: "tokio", tz: "Asia/Tokyo" },
        { id: "sydney", name: "sídney", tz: "Australia/Sydney" }
    ]

    function shows(id) {
        return !hidden.includes(id);
    }

    function setShown(id, on) {
        hidden = on ? hidden.filter(h => h !== id) : hidden.concat([id]);
        save();
    }

    function setBarHeight(value) {
        barHeight = Math.max(26, Math.min(48, value));
        save();
    }

    function setLauncherFrom(from) {
        launcherFrom = from;
        save();
    }

    function setWallpaperFrom(from) {
        wallpaperFrom = from;
        save();
    }

    function setVisualizerFrom(from) {
        visualizerFrom = from;
        save();
    }

    function setVisualizerStyle(style) {
        visualizerStyle = style;
        save();
    }

    function opposite(side) {
        return { top: "bottom", bottom: "top", left: "right", right: "left" }[side];
    }

    function setNotificationsFrom(from) {
        notificationsFrom = from;
        save();
    }

    function setNotificationsAlign(align) {
        notificationsAlign = align;
        save();
    }

    function setVolumeFrom(from) {
        volumeFrom = from;
        save();
    }

    function setPowerFrom(from) {
        powerFrom = from;
        save();
    }

    function setBarSide(side) {
        barSide = side;
        save();
    }

    // Distancia del borde de la pantalla donde empiezan las ventanas, contando la barra si está en ese lado.
    function inset(side) {
        return HyprGaps[side] + (shownSide === side ? barHeight - frame : 0);
    }

    function setUse24h(on) {
        use24h = on;
        save();
    }

    function setZone(id, on) {
        zones = on ? zones.concat([id]) : zones.filter(z => z !== id);
        save();
    }

    function save() {
        file.setText(JSON.stringify({ barHeight, barSide, launcherFrom, wallpaperFrom, visualizerFrom, visualizerStyle, powerFrom, volumeFrom, notificationsFrom, notificationsAlign, hidden, use24h, zones }, null, 2));
    }

    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
    }

    FileView {
        id: file

        path: root.dir + "/settings.json"
        watchChanges: true
        onFileChanged: reload()
        // Primer arranque, sin archivo: valen los valores por defecto.
        onLoadFailed: root.ready = true
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (typeof data.barHeight === "number")
                    root.barHeight = data.barHeight;
                if (["top", "bottom", "left", "right"].includes(data.barSide))
                    root.barSide = data.barSide;
                if (!root.ready) {
                    root.shownSide = root.barSide;
                    root.ready = true;
                }
                if (["auto", "top", "bottom"].includes(data.launcherFrom))
                    root.launcherFrom = data.launcherFrom;
                if (["auto", "top", "bottom"].includes(data.wallpaperFrom))
                    root.wallpaperFrom = data.wallpaperFrom;
                if (["auto", "top", "bottom", "off"].includes(data.visualizerFrom))
                    root.visualizerFrom = data.visualizerFrom;
                if (["wave", "peaks", "steps"].includes(data.visualizerStyle))
                    root.visualizerStyle = data.visualizerStyle;
                if (["auto", "top", "bottom", "left", "right"].includes(data.powerFrom))
                    root.powerFrom = data.powerFrom;
                if (["auto", "top", "bottom", "left", "right"].includes(data.volumeFrom))
                    root.volumeFrom = data.volumeFrom;
                if (["top", "bottom"].includes(data.notificationsFrom))
                    root.notificationsFrom = data.notificationsFrom;
                if (["left", "center", "right"].includes(data.notificationsAlign))
                    root.notificationsAlign = data.notificationsAlign;
                if (Array.isArray(data.hidden))
                    root.hidden = data.hidden;
                if (typeof data.use24h === "boolean")
                    root.use24h = data.use24h;
                if (Array.isArray(data.zones))
                    root.zones = data.zones;
            } catch (e) {}
        }
    }
}
