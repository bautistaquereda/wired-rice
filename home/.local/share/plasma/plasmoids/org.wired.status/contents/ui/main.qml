import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color hot:  "#e0607e"
    readonly property color fg:   "#e8dde6"
    readonly property color dim:  "#6e6470"
    readonly property color off:  "#3a3340"
    readonly property string mono: "JetBrains Mono"

    // ── estado ──
    property real vol: -1;  property bool muted: false
    property real mic: -1;  property bool micMuted: false
    property var sinks: []          // [id, nombre, default]
    property int signal: -1; property string ssid: ""; property bool wifiOn: true
    property var nets: []           // [inUse, signal, security, ssid, saved]
    property var saved: []
    property bool bt: false; property bool btPresent: false
    property var btDevs: []         // [mac, nombre, conectado]
    property int bat: -1; property string batState: ""; property string batTime: ""; property string batRate: ""
    property int bright: -1; property int brightMax: 1
    property string profile: ""; property var profiles: []
    property string section: "sound"

    P5Support.DataSource {
        id: sh; engine: "executable"; connectedSources: []
        onNewData: (src, data) => { root.parse(data["stdout"] || ""); disconnectSource(src) }
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function run(tag, cmd) { sh.connectSource("printf '@@" + tag + "\\n'; " + cmd + " # " + Date.now()) }
    function act(cmd) { run("act", cmd); refreshSoon.restart() }
    readonly property string pdbus: "qdbus-qt6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/PowerProfile org.kde.Solid.PowerManagement.Actions.PowerProfile."
    readonly property string bdbus: "qdbus-qt6 org.kde.ScreenBrightness /org/kde/ScreenBrightness/display0 org.kde.ScreenBrightness.Display."

    function poll() {
        run("base", "wpctl get-volume @DEFAULT_AUDIO_SINK@; echo '#'; nmcli -t -f ACTIVE,SIGNAL,SSID dev wifi list --rescan no 2>/dev/null | grep ^yes: | head -1; echo '#'; nmcli radio wifi; echo '#'; cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1; cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1; echo '#'; bluetoothctl show 2>/dev/null | grep -m1 Powered");
    }
    function refreshSection() {
        if (!expanded) return;
        if (section === "sound") run("snd", "wpctl status 2>/dev/null; echo '@@MIC'; wpctl get-volume @DEFAULT_AUDIO_SOURCE@");
        else if (section === "wifi") run("wifi", "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan no 2>/dev/null; echo '@@SAVED'; nmcli -t -f NAME,TYPE connection show 2>/dev/null | grep 802-11-wireless");
        else if (section === "bt") run("bt", "bluetoothctl devices Paired 2>/dev/null; echo '@@CONN'; bluetoothctl devices Connected 2>/dev/null");
        else run("pwr", "upower -i $(upower -e | grep -m1 BAT) 2>/dev/null | grep -E 'time to|energy-rate'; echo '@@B'; " + bdbus + "Brightness; " + bdbus + "MaxBrightness; echo '@@P'; " + pdbus + "currentProfile; echo '@@L'; " + pdbus + "profileChoices");
    }
    function parse(out) {
        const lines = out.split("\n"); const tag = (lines.shift() || "").replace("@@", "");
        const body = lines.join("\n");
        if (tag === "base") {
            const p = body.split("#\n");
            const v = (p[0] || "").match(/Volume:\s*([0-9.]+)(.*MUTED)?/);
            if (v) { vol = parseFloat(v[1]); muted = !!v[2] } else vol = -1;
            const w = (p[1] || "").trim();
            if (w) { const f = w.replace(/\\:/g, "\u0001").split(":"); signal = parseInt(f[1]); ssid = (f[2] || "").replace(/\u0001/g, ":") } else { signal = -1; ssid = "" }
            wifiOn = (p[2] || "").trim() === "enabled";
            const b = (p[3] || "").trim().split("\n"); bat = b[0] ? parseInt(b[0]) : -1; batState = b[1] || "";
            const bp = (p[4] || "").trim(); btPresent = bp.length > 0; bt = /Powered:\s*yes/.test(bp);
        } else if (tag === "snd") {
            const parts = body.split("@@MIC\n");
            const st = parts[0].split("\n"); let inAudio = false, inSinks = false; const list = [];
            for (const l of st) {
                if (/^Audio/.test(l)) inAudio = true; else if (/^Video|^Settings/.test(l)) inAudio = false;
                if (!inAudio) continue;
                if (/Sinks:/.test(l)) { inSinks = true; continue }
                if (inSinks && /├─|└─/.test(l)) inSinks = false;
                if (inSinks) { const m = l.match(/(\*)?\s+(\d+)\.\s+(.*?)\s*(\[vol:.*)?$/); if (m) list.push([m[2], m[3], !!m[1]]) }
            }
            // quita el prefijo común (p. ej. el nombre del chipset)
            if (list.length > 1) { let pre = list[0][1]; for (const s of list) while (s[1].indexOf(pre) !== 0) pre = pre.slice(0, -1);
                pre = pre.slice(0, pre.lastIndexOf(" ") + 1); if (pre.length > 4) list.forEach(s => s[1] = s[1].slice(pre.length)) }
            sinks = list;
            const m = (parts[1] || "").match(/Volume:\s*([0-9.]+)(.*MUTED)?/); if (m) { mic = parseFloat(m[1]); micMuted = !!m[2] } else mic = -1;
        } else if (tag === "wifi") {
            const parts = body.split("@@SAVED\n");
            saved = (parts[1] || "").split("\n").filter(l => l).map(l => l.replace(/\\:/g, "\u0001").split(":")[0].replace(/\u0001/g, ":"));
            const seen = {}; const list = [];
            for (const l of (parts[0] || "").split("\n")) {
                if (!l) continue; const f = l.replace(/\\:/g, "\u0001").split(":"); const name = (f[3] || "").replace(/\u0001/g, ":");
                if (!name || seen[name]) continue; seen[name] = 1;
                list.push([f[0] === "*", parseInt(f[1]) || 0, f[2] || "", name, saved.indexOf(name) >= 0]);
            }
            nets = list.slice(0, 9);
        } else if (tag === "bt") {
            const parts = body.split("@@CONN\n");
            const conn = (parts[1] || "").split("\n").map(l => l.split(" ")[1]).filter(x => x);
            btDevs = (parts[0] || "").split("\n").filter(l => /^Device /.test(l)).map(l => { const f = l.split(" "); return [f[1], f.slice(2).join(" "), conn.indexOf(f[1]) >= 0] });
        } else if (tag === "pwr") {
            const t = body.match(/time to (empty|full):\s*(.*)/); batTime = t ? (t[1] === "full" ? "full in " : "left ") + t[2].trim() : "";
            const r = body.match(/energy-rate:\s*(.*)/); batRate = r ? r[1].trim() : "";
            const b = (body.split("@@B\n")[1] || "").split("\n"); bright = parseInt(b[0]); brightMax = parseInt(b[1]) || 1;
            profile = ((body.split("@@P\n")[1] || "").split("\n")[0] || "").trim();
            profiles = ((body.split("@@L\n")[1] || "").trim()).split("\n").filter(x => x);
        }
    }
    Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.poll() }
    Timer { interval: 3000; repeat: true; running: root.expanded; onTriggered: root.refreshSection() }
    Timer { id: refreshSoon; interval: 350; onTriggered: { root.poll(); root.refreshSection() } }
    function openSection(s) { if (expanded && section === s) expanded = false; else { section = s; expanded = true; refreshSection() } }

    // ── iconos minimalistas (contorno) ──
    function speakerRows(level, mute) {
        const base = ["...#", "..##", "##.#", "#..#", "#..#", "##.#", "..##", "...#"];
        const r = base.map(x => (x + "......").split(""));
        if (mute) [[6,2],[9,2],[7,3],[8,3],[7,4],[8,4],[6,5],[9,5]].forEach(p => r[p[1]][p[0]] = "#");
        else {
            const w = [[[5,3],[5,4]], [[6,2],[7,3],[7,4],[6,5]], [[7,0],[8,1],[9,2],[9,3],[9,4],[9,5],[8,6],[7,7]]];
            w.forEach((pts, i) => pts.forEach(p => r[p[1]][p[0]] = i < level ? "#" : "+"));
        }
        return r.map(x => x.join(""));
    }
    function wifiRows(level, on) {
        const shape = [".#######.", "#.......#", "..#####..", ".#.....#.", "...###...", "..#...#..", "....#...."];
        const arcOf = [3, 3, 2, 2, 1, 1, 0];
        return shape.map((row, y) => row.replace(/#/g, (!on || arcOf[y] > level) ? "+" : "#"));
    }
    readonly property var btRows: ["..#..", "..##.", "#.#.#", ".###.", "..#..", ".###.", "#.#.#", "..##.", "..#.."]
    function batRows(pct) {
        const n = Math.max(0, Math.min(3, Math.ceil(pct / 34)));
        const mid = c => "#." + [0, 1, 2].map(i => (i < n ? "#" : ".") + ".").join("") + "#" + c;
        return ["#########.", mid("."), mid("#"), mid("."), "#########."];
    }
    readonly property var boltRows: ["..#", ".#.", "###", ".#.", "#.."]

    toolTipMainText: "wired status"
    toolTipSubText: "click an icon to open its settings"

    component Txt: Text { font.family: root.mono; font.pixelSize: 12; color: root.dim }
    component Hit: MouseArea {
        id: hit
        property string sec
        default property alias content: inner.data
        implicitWidth: inner.implicitWidth + 4; implicitHeight: 22
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onClicked: root.openSection(hit.sec)
        Row { id: inner; anchors.centerIn: parent; spacing: 3 }
        Rectangle { visible: root.expanded && root.section === hit.sec; anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 1; color: root.pink }
    }

    compactRepresentation: RowLayout {
        spacing: 12
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Hit {
            sec: "sound"
            onWheel: (w) => root.act("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%" + (w.angleDelta.y > 0 ? "+" : "-"))
            PixelIcon { rows: root.speakerRows(root.vol <= 0 ? 0 : root.vol < 0.34 ? 1 : root.vol < 0.67 ? 2 : 3, root.muted)
                        on: root.muted ? root.hot : root.pink; off: root.off }
        }
        Hit {
            sec: "wifi"
            PixelIcon { rows: root.wifiRows(root.signal < 0 ? -1 : Math.min(3, Math.round(root.signal / 33)), root.wifiOn && root.signal >= 0)
                        on: root.pink; off: root.signal < 0 ? "#5a2a36" : root.off }
        }
        Hit {
            sec: "bt"; visible: root.btPresent
            PixelIcon { rows: root.btRows; on: root.bt ? root.pink : root.off }
        }
        Hit {
            sec: "power"; visible: root.bat >= 0
            PixelIcon { rows: root.batRows(root.bat); on: root.bat <= 15 && root.batState !== "Charging" ? root.hot : root.pink; anchors.verticalCenter: parent.verticalCenter }
            PixelIcon { visible: root.batState === "Charging"; rows: root.boltRows; on: root.light; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // ── popup ──
    component Header: RowLayout {
        property string title
        Layout.fillWidth: true; spacing: 0
        Txt { text: "+-- " }
        Txt { text: title; color: root.pink }
        Txt { Layout.fillWidth: true; clip: true; text: " " + "-".repeat(90) }
        Txt { text: "+" }
    }
    // botón de texto [algo]
    component Btn: Text {
        id: bt
        signal activated()
        property bool selected: false
        font.family: root.mono; font.pixelSize: 12; font.bold: selected
        color: selected ? root.pink : (bm.containsMouse ? root.light : root.fg)
        MouseArea { id: bm; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bt.activated() }
    }
    // fila clickeable de lista
    component Item2: MouseArea {
        id: it
        property string ltext
        property string rtext
        property bool selected: false
        Layout.fillWidth: true; implicitHeight: 20
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        Rectangle { anchors.fill: parent; color: root.pink; opacity: it.containsMouse ? 0.08 : 0 }
        Txt { anchors.verticalCenter: parent.verticalCenter; x: 2; width: parent.width - rt.width - 12; elide: Text.ElideRight
              text: (it.selected ? "> " : "  ") + it.ltext; color: it.selected ? root.pink : (it.containsMouse ? root.light : root.fg); font.bold: it.selected }
        Txt { id: rt; anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 2; text: it.rtext }
    }
    // barra ascii arrastrable
    TextMetrics { id: cw; font.family: root.mono; font.pixelSize: 12; text: "#" }
    component Slider: Item {
        id: sl
        property real value: 0
        property bool active: true
        signal picked(real v)
        Layout.fillWidth: true; implicitHeight: cw.height
        readonly property int slots: Math.max(4, Math.floor(width / cw.advanceWidth) - 2)
        readonly property int f: Math.round(Math.max(0, Math.min(1, value)) * slots)
        Row {
            Txt { text: "[" }
            Txt { text: "#".repeat(Math.max(0, sl.f)); color: sl.active ? root.pink : root.dim }
            Txt { text: ".".repeat(Math.max(0, sl.slots - sl.f)) }
            Txt { text: "]" }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: sl.active
            function pick(x) { sl.picked(Math.max(0, Math.min(1, (x - cw.advanceWidth) / (sl.slots * cw.advanceWidth)))) }
            onPressed: (m) => pick(m.x)
            onPositionChanged: (m) => { if (pressed) pick(m.x) }
            onReleased: refreshSoon.restart()
            onWheel: (w) => sl.picked(Math.max(0, Math.min(1, sl.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 360; Layout.preferredWidth: 360; Layout.maximumWidth: 360
        Layout.minimumHeight: col.implicitHeight + 24; Layout.preferredHeight: col.implicitHeight + 24
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 6
            RowLayout {
                spacing: 12
                Repeater {
                    model: [["sound", "sound"], ["wifi", "wifi"], ["bt", "bluetooth"], ["power", "power"]]
                    Btn { text: root.section === modelData[0] ? "[" + modelData[1] + "]" : " " + modelData[1] + " "
                          selected: root.section === modelData[0]; visible: modelData[0] !== "bt" || root.btPresent
                          onActivated: { root.section = modelData[0]; root.refreshSection() } }
                }
            }

            // ---------- SONIDO ----------
            ColumnLayout {
                visible: root.section === "sound"; Layout.fillWidth: true; spacing: 6
                Header { title: "output " + (root.muted ? "mute" : Math.round(root.vol * 100) + "%") }
                RowLayout { Layout.fillWidth: true
                    Btn { text: root.muted ? "[x]" : "[ ]"; selected: root.muted; onActivated: root.act("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") }
                    Slider { value: root.vol; active: !root.muted
                             onPicked: (v) => { root.vol = v; root.run("act", "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ " + v.toFixed(2)) } }
                }
                Header { title: "mic " + (root.micMuted ? "mute" : (root.mic >= 0 ? Math.round(root.mic * 100) + "%" : "--")) }
                RowLayout { Layout.fillWidth: true
                    Btn { text: root.micMuted ? "[x]" : "[ ]"; selected: root.micMuted; onActivated: root.act("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle") }
                    Slider { value: root.mic; active: !root.micMuted
                             onPicked: (v) => { root.mic = v; root.run("act", "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SOURCE@ " + v.toFixed(2)) } }
                }
                Header { title: "device" }
                Repeater {
                    model: root.sinks
                    Item2 { ltext: modelData[1].toLowerCase(); rtext: modelData[2] ? "*" : ""; selected: modelData[2]
                            onClicked: root.act("wpctl set-default " + modelData[0]) }
                }
                RowLayout { Layout.topMargin: 4
                    Btn { text: "[mixer]"; onActivated: { root.run("act", "systemsettings kcm_pulseaudio"); root.expanded = false } }
                }
            }

            // ---------- WIFI ----------
            ColumnLayout {
                visible: root.section === "wifi"; Layout.fillWidth: true; spacing: 6
                Header { title: root.wifiOn ? (root.ssid ? "connected: " + root.ssid.toLowerCase() : "disconnected") : "wifi off" }
                RowLayout { spacing: 14
                    Btn { text: root.wifiOn ? "[on]" : "[off]"; selected: root.wifiOn; onActivated: root.act("nmcli radio wifi " + (root.wifiOn ? "off" : "on")) }
                    Btn { text: "[scan]"; visible: root.wifiOn; onActivated: root.act("nmcli dev wifi rescan") }
                }
                Repeater {
                    model: root.wifiOn ? root.nets : []
                    Item2 {
                        readonly property int lv: Math.min(4, Math.max(1, Math.round(modelData[1] / 25)))
                        ltext: modelData[3].toLowerCase() + (modelData[4] && !modelData[0] ? "  ~" : "")
                        rtext: "|".repeat(lv) + ".".repeat(4 - lv) + (modelData[2] && modelData[2] !== "--" ? " *" : "  ")
                        selected: modelData[0]
                        onClicked: {
                            if (modelData[0]) return;
                            if (modelData[4]) root.act("nmcli connection up id " + root.q(modelData[3]));
                            else if (!modelData[2] || modelData[2] === "--") root.act("nmcli dev wifi connect " + root.q(modelData[3]));
                            else { root.run("act", "systemsettings kcm_networkmanagement"); root.expanded = false }
                        }
                    }
                }
                Txt { visible: root.wifiOn; text: "  ~ saved   * secured"; font.pixelSize: 10 }
                RowLayout { Layout.topMargin: 4
                    Btn { text: "[network settings]"; onActivated: { root.run("act", "systemsettings kcm_networkmanagement"); root.expanded = false } }
                }
            }

            // ---------- BLUETOOTH ----------
            ColumnLayout {
                visible: root.section === "bt"; Layout.fillWidth: true; spacing: 6
                Header { title: root.bt ? "bluetooth on" : "bluetooth off" }
                Btn { text: root.bt ? "[on]" : "[off]"; selected: root.bt; onActivated: root.act("bluetoothctl power " + (root.bt ? "off" : "on")) }
                Header { title: "devices"; visible: root.bt }
                Repeater {
                    model: root.bt ? root.btDevs : []
                    Item2 { ltext: modelData[1].toLowerCase(); rtext: modelData[2] ? "[connected]" : "[connect]"; selected: modelData[2]
                            onClicked: root.act("bluetoothctl " + (modelData[2] ? "disconnect " : "connect ") + modelData[0]) }
                }
                Txt { visible: root.bt && root.btDevs.length === 0; text: "  no paired devices" }
                RowLayout { Layout.topMargin: 4
                    Btn { text: "[bluetooth settings]"; onActivated: { root.run("act", "systemsettings kcm_bluetooth"); root.expanded = false } }
                }
            }

            // ---------- ENERGIA ----------
            ColumnLayout {
                visible: root.section === "power"; Layout.fillWidth: true; spacing: 6
                Header { title: "battery " + root.bat + "%" + (root.batState === "Charging" ? " +" : "") }
                Slider { value: root.bat / 100; active: false }
                Txt { text: "  " + (root.batState === "Charging" ? "charging" : root.batState === "Discharging" ? "on battery" : root.batState.toLowerCase())
                            + (root.batTime ? "  ·  " + root.batTime : "") + (root.batRate ? "  ·  " + root.batRate : ""); color: root.fg }
                Header { title: "brightness " + (root.bright >= 0 ? Math.round(root.bright / root.brightMax * 100) + "%" : "--") }
                Slider { value: root.bright >= 0 ? root.bright / root.brightMax : 0; active: root.bright >= 0
                         onPicked: (v) => { const n = Math.max(Math.round(root.brightMax * 0.02), Math.round(v * root.brightMax)); root.bright = n;
                                            root.run("act", root.bdbus + "SetBrightness " + n + " 0") } }
                Header { title: "profile" }
                RowLayout { spacing: 12
                    Repeater {
                        model: root.profiles
                        Btn {
                            readonly property var names: ({ "power-saver": "saver", "balanced": "balanced", "performance": "performance" })
                            text: root.profile === modelData ? "[" + (names[modelData] || modelData) + "]" : " " + (names[modelData] || modelData) + " "
                            selected: root.profile === modelData
                            onActivated: root.act(root.pdbus + "setProfile " + modelData)
                        }
                    }
                }
                RowLayout { Layout.topMargin: 4
                    Btn { text: "[power settings]"; onActivated: { root.run("act", "systemsettings kcm_powerdevilprofilesconfig"); root.expanded = false } }
                }
            }
            Txt { Layout.fillWidth: true; clip: true; text: "+" + "-".repeat(90) }
        }
    }
}
