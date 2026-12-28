pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Solo se consulta mientras algún panel está abierto.
    property int viewers: 0
    readonly property bool active: viewers > 0
    readonly property int historySize: 60

    property real cpu: 0
    property var cores: []
    property var cpuHistory: []
    property real cpuTemp: 0
    property real cpuMhz: 0
    property var loads: [0, 0, 0]
    property real uptime: 0
    property real memUsed: 0
    property real memCached: 0
    property real memTotal: 0
    property var memHistory: []
    property real swapUsed: 0
    property real swapTotal: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property bool hasGpu: false
    property real gpu: 0
    property var gpuHistory: []
    property real gpuTemp: 0
    property real vramUsed: 0
    property real vramTotal: 0
    property real netDown: 0
    property real netUp: 0
    property var netDownHistory: []
    property var netUpHistory: []
    // Cada elemento: { name, cpu, mem }
    property var procs: []

    property var lastCpu: ({})
    property var lastNet: null

    // top mide la carga entre sus dos pasadas (ps solo da la media desde que arrancó el proceso).
    readonly property string script: `
export LC_ALL=C
grep '^cpu' /proc/stat
grep -E '^(MemTotal|MemAvailable|Cached|SwapTotal|SwapFree):' /proc/meminfo
echo "load $(cut -d' ' -f1-3 /proc/loadavg)"
echo "up $(cut -d' ' -f1 /proc/uptime)"
echo "mhz $(awk '/cpu MHz/{s+=$4;n++}END{print s/n}' /proc/cpuinfo)"
echo "disk $(df -P / | awk 'NR==2{print $3*1024, $2*1024}')"
echo "net $(awk 'NR>2 && $1!="lo:"{r+=$2;t+=$10}END{print r+0, t+0}' /proc/net/dev)"
for h in /sys/class/hwmon/hwmon*; do
  case $(cat $h/name) in k10temp|coretemp) echo "cputemp $(cat $h/temp1_input)";; esac
done
best=0
for d in /sys/class/drm/card?/device; do
  t=$(cat $d/mem_info_vram_total 2>/dev/null) || continue
  if [ "$t" -gt "$best" ]; then
    best=$t
    g="gpu $(cat $d/gpu_busy_percent) $(cat $d/mem_info_vram_used) $t $(cat $d/hwmon/hwmon*/temp1_input | head -1)"
  fi
done
echo "$g"
top -bn2 -d0.3 -w512 -o %CPU | awk '/^top -/{n=0;f=0;delete l} /^ *PID/{f=1;next} f&&n<5{l[n++]=$9" "$10" "$12} END{for(i=0;i<n;i++)print "ps " l[i]}'
`

    function push(list, v) {
        return list.concat([v]).slice(-historySize);
    }

    function busy(n, key) {
        const idle = n[3] + n[4];
        const total = n.reduce((a, b) => a + b, 0);
        const last = lastCpu[key];
        lastCpu[key] = { idle, total };
        return last && total > last.total ? 1 - (idle - last.idle) / (total - last.total) : -1;
    }

    function parse(text) {
        const mem = {};
        const coreNow = [];
        const procNow = [];
        let sawGpu = false;
        for (const line of text.split("\n")) {
            const f = line.trim().split(/\s+/);
            if (f[0] === "cpu") {
                const v = busy(f.slice(1).map(Number), "all");
                if (v >= 0) {
                    cpu = v;
                    cpuHistory = push(cpuHistory, v);
                }
            } else if (/^cpu\d+$/.test(f[0])) {
                coreNow.push(Math.max(0, busy(f.slice(1).map(Number), f[0])));
            } else if (f[0].endsWith(":")) {
                mem[f[0]] = Number(f[1]) * 1024;
            } else if (f[0] === "load") {
                loads = f.slice(1, 4).map(Number);
            } else if (f[0] === "up") {
                uptime = Number(f[1]);
            } else if (f[0] === "mhz") {
                cpuMhz = Number(f[1]);
            } else if (f[0] === "disk") {
                diskUsed = Number(f[1]);
                diskTotal = Number(f[2]);
            } else if (f[0] === "net") {
                const now = Date.now();
                const rx = Number(f[1]), tx = Number(f[2]);
                if (lastNet && now > lastNet.t) {
                    const dt = (now - lastNet.t) / 1000;
                    netDown = Math.max(0, (rx - lastNet.rx) / dt);
                    netUp = Math.max(0, (tx - lastNet.tx) / dt);
                    netDownHistory = push(netDownHistory, netDown);
                    netUpHistory = push(netUpHistory, netUp);
                }
                lastNet = { rx, tx, t: now };
            } else if (f[0] === "cputemp") {
                cpuTemp = Number(f[1]) / 1000;
            } else if (f[0] === "gpu" && f.length >= 4) {
                sawGpu = true;
                gpu = Number(f[1]) / 100;
                gpuHistory = push(gpuHistory, gpu);
                vramUsed = Number(f[2]);
                vramTotal = Number(f[3]);
                gpuTemp = Number(f[4] ?? 0) / 1000;
            } else if (f[0] === "ps" && f.length >= 4) {
                procNow.push({ cpu: Number(f[1]), mem: Number(f[2]), name: f.slice(3).join(" ") });
            }
        }
        hasGpu = sawGpu;
        if (coreNow.length > 0)
            cores = coreNow;
        procs = procNow;
        memTotal = mem["MemTotal:"] ?? 0;
        memUsed = memTotal - (mem["MemAvailable:"] ?? 0);
        memCached = mem["Cached:"] ?? 0;
        memHistory = push(memHistory, memTotal > 0 ? memUsed / memTotal : 0);
        swapTotal = mem["SwapTotal:"] ?? 0;
        swapUsed = swapTotal - (mem["SwapFree:"] ?? 0);
    }

    function poll() {
        if (!proc.running)
            proc.running = true;
    }

    onActiveChanged: {
        if (active) {
            // Los porcentajes y velocidades son diferencias: sin muestra previa no existen.
            lastCpu = ({});
            lastNet = null;
            poll();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: root.poll()
    }

    Process {
        id: proc

        command: ["sh", "-c", root.script]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }
}
