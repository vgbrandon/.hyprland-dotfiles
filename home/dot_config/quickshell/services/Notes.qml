pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Fuera del repo: las notas son archivos Markdown que se pueden abrir con cualquier editor.
    readonly property string dir: Quickshell.env("HOME") + "/Documents/notas"
    property var notes: []
    // Nombre de archivo de la nota abierta.
    property string selected: ""
    property string query: ""
    // La nota recién creada recibe el foco en el título al cargarse.
    property bool fresh: false

    readonly property var shown: {
        const q = query.trim().toLowerCase();
        return q === "" ? notes : notes.filter(n => n.text.includes(q));
    }

    function refresh() {
        list.running = true;
    }

    function create() {
        const file = Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss") + ".md";
        query = "";
        fresh = true;
        selected = file;
        make.command = ["sh", "-c", 'mkdir -p "$1" && printf "# Nueva nota\\n\\n" > "$1/$2"', "sh", dir, file];
        make.running = true;
    }

    function remove(file) {
        drop.command = ["rm", "-f", dir + "/" + file];
        drop.running = true;
    }

    // «Hoy», «Ayer», día de la semana o fecha corta.
    function when(mtime) {
        const d = new Date(mtime * 1000);
        const days = Math.floor((new Date().setHours(0, 0, 0, 0) - new Date(d).setHours(0, 0, 0, 0)) / 86400000);
        if (days <= 0)
            return "Hoy";
        if (days === 1)
            return "Ayer";
        if (days < 7)
            return ["Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"][d.getDay()];
        return d.getDate() + " " + ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"][d.getMonth()];
    }

    onNotesChanged: {
        if (!notes.some(n => n.file === selected) && !make.running)
            selected = notes[0]?.file ?? "";
    }

    Process {
        id: list

        command: ["python3", "-I", "-c", `
import json, os, sys
d = sys.argv[1]
os.makedirs(d, exist_ok=True)
out = []
for f in os.listdir(d):
    if not f.endswith(".md"):
        continue
    p = os.path.join(d, f)
    try:
        txt = open(p, encoding="utf-8").read()
    except OSError:
        continue
    lines = txt.split("\\n")
    titled = lines[0].startswith("#")
    title = lines[0].lstrip("#").strip() if titled else os.path.splitext(f)[0]
    rest = [l for l in (lines[1:] if titled else lines) if l.strip()]
    out.append({"file": f, "title": title or "Sin título", "snippet": (rest[0] if rest else "")[:120], "mtime": os.path.getmtime(p), "text": txt[:20000].lower()})
out.sort(key=lambda n: -n["mtime"])
print(json.dumps(out))
`, root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.notes = JSON.parse(text);
                } catch (e) {
                    root.notes = [];
                }
            }
        }
    }

    Process {
        id: make

        onExited: root.refresh()
    }

    Process {
        id: drop

        onExited: root.refresh()
    }

    Component.onCompleted: refresh()
}
