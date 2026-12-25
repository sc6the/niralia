pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads system usage from the kernel, only while a visible widget asks for it.
Singleton {
    id: stats
    property int users: 0
    property real cpu: 0
    // Usage is the difference between two readings.
    property bool cpuReady: false
    property real memory: 0
    property real gpu: -1
    property real disk: 0
    property int temperature: 0
    property string memoryText: ""
    property string diskText: ""
    property real download: 0
    property real upload: 0
    property var cpuHistory: []
    property var memoryHistory: []
    property string gpuPath: ""
    property string heatPath: ""
    property var lastCpu: null
    property var lastNet: null

    function rate(bytes: real): string {
        return bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + " MB/s" : Math.round(bytes / 1024) + " KB/s";
    }
    function remember(history: var, value: real): var { return history.concat(value).slice(-40); }

    onUsersChanged: if (users === 0) { lastCpu = null; lastNet = null; cpuReady = false; }

    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: stats.users > 0
        onTriggered: {
            cpuFile.reload();
            memoryFile.reload();
            netFile.reload();
            if (stats.gpuPath) gpuFile.reload();
            if (stats.heatPath) heatFile.reload();
        }
    }
    Timer { interval: 500; running: stats.users > 0 && !stats.cpuReady; onTriggered: cpuFile.reload() }
    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: stats.users > 0
        onTriggered: diskUsage.running = true
    }

    FileView {
        id: cpuFile
        path: "/proc/stat"
        onLoaded: {
            const fields = text().slice(0, text().indexOf("\n")).trim().split(/\s+/).slice(1, 9).map(Number);
            const sample = {idle: fields[3] + fields[4], total: fields.reduce((sum, value) => sum + value, 0)};
            const last = stats.lastCpu;
            // Too close together to tell anything.
            if (last && sample.total - last.total < 20)
                return;
            if (last && sample.total > last.total) {
                stats.cpu = Math.max(0, 1 - (sample.idle - last.idle) / (sample.total - last.total));
                stats.cpuReady = true;
                stats.cpuHistory = stats.remember(stats.cpuHistory, stats.cpu);
            }
            stats.lastCpu = sample;
        }
    }
    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        onLoaded: {
            const read = name => Number(text().match(new RegExp("^" + name + ":\\s+(\\d+)", "m"))?.[1] ?? 0);
            const total = read("MemTotal"), used = total - read("MemAvailable");
            stats.memory = total ? used / total : 0;
            stats.memoryText = (used / 1048576).toFixed(1) + " / " + (total / 1048576).toFixed(1) + " GB";
            stats.memoryHistory = stats.remember(stats.memoryHistory, stats.memory);
        }
    }
    FileView {
        id: netFile
        path: "/proc/net/dev"
        onLoaded: {
            const sample = {time: Date.now(), down: 0, up: 0};
            for (const line of text().split("\n").slice(2)) {
                const fields = line.trim().split(/[:\s]+/);
                // Only physical links, so traffic through a VPN or container is not counted twice.
                if (/^(en|eth|wl|ww)/.test(fields[0])) {
                    sample.down += Number(fields[1]);
                    sample.up += Number(fields[9]);
                }
            }
            const last = stats.lastNet, seconds = last ? (sample.time - last.time) / 1000 : 0;
            if (seconds > 0) {
                stats.download = Math.max(0, (sample.down - last.down) / seconds);
                stats.upload = Math.max(0, (sample.up - last.up) / seconds);
            }
            stats.lastNet = sample;
        }
    }
    FileView {
        id: gpuFile
        path: stats.gpuPath
        printErrors: false
        onLoaded: stats.gpu = Number(text()) / 100
    }
    FileView {
        id: heatFile
        path: stats.heatPath
        printErrors: false
        onLoaded: stats.temperature = Math.round(Number(text()) / 1000)
    }
    Process {
        running: true
        command: ["sh", "-c", "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && echo \"gpu $f\" && break; done; " +
            "for h in /sys/class/hwmon/*; do case $(cat \"$h/name\") in k10temp|coretemp|zenpower) echo \"heat $h/temp1_input\"; break;; esac; done"]
        stdout: SplitParser {
            onRead: line => {
                const [kind, path] = line.split(" ");
                if (kind === "gpu") stats.gpuPath = path;
                else stats.heatPath = path;
            }
        }
    }
    Process {
        id: diskUsage
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [used, size] = (text.trim().split("\n")[1] ?? "0 0").trim().split(/\s+/).map(Number);
                stats.disk = size ? used / size : 0;
                stats.diskText = Math.round(used / 1e9) + " / " + Math.round(size / 1e9) + " GB";
            }
        }
    }
}
