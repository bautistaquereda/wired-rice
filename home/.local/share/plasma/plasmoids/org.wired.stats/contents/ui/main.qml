import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color hot:  "#e0607e"
    readonly property color fg:   "#e8dde6"
    readonly property color dim:  "#6e6470"
    readonly property color faint: "#2a2332"
    readonly property string mono: "JetBrains Mono"

    // ── sensores ──
    Sensors.Sensor { id: cpu;   sensorId: "cpu/all/usage";               updateRateLimit: 1000 }
    Sensors.Sensor { id: freq;  sensorId: "cpu/all/averageFrequency";    updateRateLimit: 2000 }
    Sensors.Sensor { id: ncpu;  sensorId: "cpu/all/coreCount" }
    Sensors.Sensor { id: temp;  sensorId: "cpu/all/averageTemperature";  updateRateLimit: 2000 }
    Sensors.Sensor { id: ram;   sensorId: "memory/physical/usedPercent"; updateRateLimit: 1500 }
    Sensors.Sensor { id: mUsed; sensorId: "memory/physical/used";        updateRateLimit: 2000 }
    Sensors.Sensor { id: mTot;  sensorId: "memory/physical/total" }
    Sensors.Sensor { id: mApp;  sensorId: "memory/physical/application"; updateRateLimit: 2000 }
    Sensors.Sensor { id: mCache; sensorId: "memory/physical/cache";      updateRateLimit: 2000 }
    Sensors.Sensor { id: mFree; sensorId: "memory/physical/free";        updateRateLimit: 2000 }
    Sensors.Sensor { id: sUsed; sensorId: "memory/swap/used";            updateRateLimit: 3000 }
    Sensors.Sensor { id: sTot;  sensorId: "memory/swap/total" }
    Sensors.Sensor { id: down;  sensorId: "network/all/download";        updateRateLimit: 1000 }
    Sensors.Sensor { id: up;    sensorId: "network/all/upload";          updateRateLimit: 1000 }
    Sensors.Sensor { id: totDn; sensorId: "network/all/totalDownload";   updateRateLimit: 3000 }
    Sensors.Sensor { id: totUp; sensorId: "network/all/totalUpload";     updateRateLimit: 3000 }
    Sensors.Sensor { id: dRead; sensorId: "disk/all/read";               updateRateLimit: 2000 }
    Sensors.Sensor { id: dWrite; sensorId: "disk/all/write";             updateRateLimit: 2000 }
    Sensors.Sensor { id: uptime; sensorId: "os/system/uptime";           updateRateLimit: 10000 }

    // historial para los gráficos
    property var hCpu: []
    property var hDn: []
    property var hUp: []
    function push(arr, v) { const a = arr.slice(-47); a.push(v > 0 ? v : 0); return a }
    Timer { interval: 1000; repeat: true; running: true
        onTriggered: { root.hCpu = root.push(root.hCpu, cpu.value); root.hDn = root.push(root.hDn, down.value); root.hUp = root.push(root.hUp, up.value) } }

    // ── comandos (top de procesos, discos, red) ──
    property string section: "cpu"
    property var topCpu: []
    property var topMem: []
    property var disks: []
    property string load: ""
    property var ifaces: []
    P5Support.DataSource {
        id: sh; engine: "executable"; connectedSources: []
        onNewData: (src, data) => { root.parse(data["stdout"] || ""); disconnectSource(src) }
    }
    function run(tag, cmd) { sh.connectSource("printf '@@" + tag + "\\n'; " + cmd + " # " + Date.now()) }
    function refresh() {
        if (section === "cpu") {
            run("tcpu", "ps -eo comm:22,%cpu --sort=-%cpu --no-headers | head -6");
            run("load", "cat /proc/loadavg");
        } else if (section === "mem") {
            run("tmem", "ps -eo comm:22,rss --sort=-rss --no-headers | head -6");
            run("disk", "df -B1 --output=target,used,size -x tmpfs -x devtmpfs -x efivarfs -x overlay | tail -n +2 | grep -E ' (/|/home|/boot)? ' ; df -B1 --output=target,used,size / /home 2>/dev/null | tail -n +2");
        } else {
            run("net", "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev 2>/dev/null | grep ':connected:'; echo '--'; ip -4 -o addr show scope global 2>/dev/null | awk '{print $2\" \"$4}'");
        }
    }
    function parse(out) {
        const lines = out.split("\n"); const tag = (lines.shift() || "").replace("@@", "");
        const rows = lines.filter(l => l.trim().length);
        if (tag === "tcpu") topCpu = rows.map(l => { const m = l.match(/^(.*?)\s+([0-9.]+)$/); return m ? [m[1].trim(), parseFloat(m[2])] : [l, 0] });
        else if (tag === "tmem") topMem = rows.map(l => { const m = l.match(/^(.*?)\s+([0-9]+)$/); return m ? [m[1].trim(), parseInt(m[2]) * 1024] : [l, 0] });
        else if (tag === "load") load = (rows[0] || "").split(" ").slice(0, 3).join("  ");
        else if (tag === "disk") {
            const seen = {}; const out2 = [];
            rows.forEach(l => { const f = l.trim().split(/\s+/); if (f.length === 3 && !seen[f[0]]) { seen[f[0]] = 1; out2.push([f[0], parseFloat(f[1]), parseFloat(f[2])]) } });
            disks = out2;
        } else if (tag === "net") {
            const i = rows.indexOf("--"); const devs = rows.slice(0, i < 0 ? rows.length : i); const ips = i < 0 ? [] : rows.slice(i + 1);
            ifaces = devs.map(l => { const f = l.replace(/\\:/g, "\u0001").split(":"); const ip = ips.find(x => x.split(" ")[0] === f[0]);
                return [f[0], f[1], (f[3] || "").replace(/\u0001/g, ":"), ip ? ip.split(" ")[1] : "-"] });
        }
    }
    Timer { interval: 2000; repeat: true; running: root.expanded; triggeredOnStart: true; onTriggered: root.refresh() }
    function openSection(s) { if (expanded && section === s) expanded = false; else { section = s; expanded = true; refresh() } }

    // ── formato ──
    function bytes(b) {
        if (!(b >= 0)) return "--";
        const u = ["B", "K", "M", "G", "T"]; let i = 0; while (b >= 1024 && i < u.length - 1) { b /= 1024; i++ }
        return (i >= 3 ? b.toFixed(1) : Math.round(b)) + u[i];
    }
    function bar(pct, n) { const f = Math.max(0, Math.min(n, Math.round(pct / 100 * n))); return ["|".repeat(f), ".".repeat(n - f)] }
    function dur(s) { s = Math.floor(s || 0); const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60); return (d ? d + "d " : "") + h + "h " + m + "m" }

    // ── iconos minimalistas ──
    readonly property var icCpu:  ["..#.#.#..", ".#######.", "##.....##", ".#.###.#.", "##.#.#.##", ".#.###.#.", "##.....##", ".#######.", "..#.#.#.."]
    readonly property var icRam:  ["###########", "#.#.#.#.#.#", "#.........#", "###########", ".#.#.#.#.#."]
    readonly property var icTemp: [".#.", "#.#", "#.#", "#.#", "###", "###", ".#."]
    readonly property var icDown: ["..#..", "..#..", "..#..", "#.#.#", ".###.", "..#.."]
    readonly property var icUp:   ["..#..", ".###.", "#.#.#", "..#..", "..#..", "..#.."]

    component Txt: Text { font.family: root.mono; font.pixelSize: 12; color: root.dim }
    component AsciiBar: Row {
        property real pct: 0
        property int slots: 6
        property color tone: pct > 85 ? root.hot : root.pink
        readonly property var b: root.bar(pct, slots)
        Txt { text: "[" }
        Txt { text: parent.b[0]; color: parent.tone }
        Txt { text: parent.b[1] }
        Txt { text: "]" }
    }
    component Hit: MouseArea {
        id: hit
        property string sec
        default property alias content: inner.data
        implicitWidth: inner.implicitWidth; implicitHeight: 22
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: root.openSection(hit.sec)
        Row { id: inner; anchors.verticalCenter: parent.verticalCenter; spacing: 6
              opacity: hit.containsMouse || (root.expanded && root.section === hit.sec) ? 1 : 0.9 }
        Rectangle { visible: root.expanded && root.section === hit.sec; anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 1; color: root.pink }
    }

    compactRepresentation: RowLayout {
        spacing: 16
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Hit {
            sec: "cpu"
            PixelIcon { rows: root.icCpu; anchors.verticalCenter: parent.verticalCenter; on: root.pink }
            AsciiBar { pct: cpu.value || 0; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: String(Math.round(cpu.value || 0)).padStart(2, " ") + "%"; color: root.fg; anchors.verticalCenter: parent.verticalCenter }
            PixelIcon { visible: temp.value > 0; rows: root.icTemp; anchors.verticalCenter: parent.verticalCenter; on: temp.value > 80 ? root.hot : root.dim }
            Txt { visible: temp.value > 0; text: Math.round(temp.value) + "°"; anchors.verticalCenter: parent.verticalCenter; leftPadding: -3 }
        }
        Hit {
            sec: "mem"
            PixelIcon { rows: root.icRam; anchors.verticalCenter: parent.verticalCenter; on: root.pink }
            AsciiBar { pct: ram.value || 0; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: Math.round(ram.value || 0) + "%"; color: root.fg; anchors.verticalCenter: parent.verticalCenter }
        }
        Hit {
            sec: "net"
            PixelIcon { rows: root.icDown; anchors.verticalCenter: parent.verticalCenter; on: root.pink }
            Txt { text: root.bytes(down.value).padStart(4, " "); color: root.fg; anchors.verticalCenter: parent.verticalCenter }
            PixelIcon { rows: root.icUp; anchors.verticalCenter: parent.verticalCenter; on: root.light }
            Txt { text: root.bytes(up.value).padStart(4, " "); color: root.fg; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // ── popup detallado ──
    component Header: RowLayout {
        property string title
        Layout.fillWidth: true; spacing: 0
        Txt { text: "+-- " }
        Txt { text: title; color: root.pink }
        Txt { Layout.fillWidth: true; clip: true; text: " " + "-".repeat(90) }
        Txt { text: "+" }
    }
    component KV: RowLayout {
        property string k
        property string v
        property color vc: root.fg
        Layout.fillWidth: true
        Txt { text: k; Layout.preferredWidth: 110 }
        Txt { text: v; color: vc; Layout.fillWidth: true; elide: Text.ElideRight }
    }
    component Graph: Item {
        property var values: []
        property real maxv: 100
        property color tone: root.pink
        Layout.fillWidth: true; Layout.preferredHeight: 34
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: root.faint; border.width: 1 }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: 2 }
            spacing: 1
            Repeater {
                model: values
                Rectangle {
                    readonly property real m: Math.max(parent.parent.maxv, 1)
                    width: 6; height: Math.max(1, Math.round(Math.min(1, modelData / m) * 30 / 2) * 2)
                    anchors.bottom: parent.bottom
                    color: parent.parent.tone; opacity: 0.35 + 0.65 * Math.min(1, modelData / m)
                }
            }
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 400; Layout.preferredWidth: 400; Layout.maximumWidth: 400
        Layout.minimumHeight: col.implicitHeight + 24; Layout.preferredHeight: col.implicitHeight + 24
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 6
            // pestañas
            RowLayout {
                spacing: 14
                Repeater {
                    model: [["cpu", "cpu"], ["mem", "memory"], ["net", "network"]]
                    Text {
                        text: root.section === modelData[0] ? "[" + modelData[1] + "]" : " " + modelData[1] + " "
                        font.family: root.mono; font.pixelSize: 12; font.bold: root.section === modelData[0]
                        color: root.section === modelData[0] ? root.pink : (tm.containsMouse ? root.light : root.dim)
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { root.section = modelData[0]; root.refresh() } }
                    }
                }
            }

            // ---------- CPU ----------
            ColumnLayout {
                visible: root.section === "cpu"; Layout.fillWidth: true; spacing: 6
                Header { title: "cpu " + Math.round(cpu.value || 0) + "%" }
                Graph { values: root.hCpu; maxv: 100 }
                KV { k: "frequency"; v: freq.value > 0 ? (freq.value / 1000).toFixed(2) + " ghz" : "--" }
                KV { k: "temperature"; v: temp.value > 0 ? Math.round(temp.value) + "°c" : "--"; vc: temp.value > 80 ? root.hot : root.fg }
                KV { k: "load 1/5/15"; v: root.load || "--" }
                KV { k: "uptime"; v: root.dur(uptime.value) }
                Header { title: "cores" }
                GridLayout {
                    columns: 2; columnSpacing: 18; rowSpacing: 2; Layout.fillWidth: true
                    Repeater {
                        model: Math.max(0, ncpu.value || 0)
                        Row {
                            spacing: 4
                            Sensors.Sensor { id: core; sensorId: "cpu/cpu" + index + "/usage"; updateRateLimit: 1500 }
                            Txt { text: "c" + index }
                            AsciiBar { pct: core.value || 0; slots: 10 }
                            Txt { text: String(Math.round(core.value || 0)).padStart(3, " ") + "%"; color: root.fg }
                        }
                    }
                }
                Header { title: "processes" }
                Repeater {
                    model: root.topCpu
                    KV { k: modelData[0].toLowerCase().slice(0, 14); v: modelData[1].toFixed(1) + "%"; vc: modelData[1] > 50 ? root.hot : root.fg }
                }
            }

            // ---------- MEMORIA ----------
            ColumnLayout {
                visible: root.section === "mem"; Layout.fillWidth: true; spacing: 6
                Header { title: "memory " + Math.round(ram.value || 0) + "%" }
                Row { spacing: 8
                    AsciiBar { pct: ram.value || 0; slots: 34 }
                }
                KV { k: "used"; v: root.bytes(mUsed.value) + " / " + root.bytes(mTot.value) }
                KV { k: "apps"; v: root.bytes(mApp.value) }
                KV { k: "cache"; v: root.bytes(mCache.value) }
                KV { k: "free"; v: root.bytes(mFree.value) }
                KV { k: "swap"; v: root.bytes(sUsed.value) + " / " + root.bytes(sTot.value) }
                Header { title: "disks" }
                Repeater {
                    model: root.disks
                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        Txt { text: modelData[0]; Layout.preferredWidth: 60; elide: Text.ElideRight }
                        AsciiBar { pct: modelData[2] > 0 ? modelData[1] / modelData[2] * 100 : 0; slots: 16 }
                        Txt { text: root.bytes(modelData[1]) + "/" + root.bytes(modelData[2]); color: root.fg }
                    }
                }
                KV { k: "read / write"; v: root.bytes(dRead.value) + "/s  " + root.bytes(dWrite.value) + "/s" }
                Header { title: "processes" }
                Repeater {
                    model: root.topMem
                    KV { k: modelData[0].toLowerCase().slice(0, 14); v: root.bytes(modelData[1]) }
                }
            }

            // ---------- RED ----------
            ColumnLayout {
                visible: root.section === "net"; Layout.fillWidth: true; spacing: 6
                Header { title: "down " + root.bytes(down.value) + "/s" }
                Graph { values: root.hDn; maxv: Math.max.apply(null, root.hDn.concat([1024])); tone: root.pink }
                Header { title: "up " + root.bytes(up.value) + "/s" }
                Graph { values: root.hUp; maxv: Math.max.apply(null, root.hUp.concat([1024])); tone: root.light }
                KV { k: "total down"; v: root.bytes(totDn.value) }
                KV { k: "total up"; v: root.bytes(totUp.value) }
                Header { title: "interfaces" }
                Repeater {
                    model: root.ifaces
                    KV { k: modelData[0]; v: modelData[3] + "  " + modelData[2].toLowerCase() }
                }
            }
            Txt { Layout.fillWidth: true; clip: true; text: "+" + "-".repeat(90) }
        }
    }
}
