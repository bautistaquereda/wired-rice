import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5

// Full-screen transparent layer that sits on the desktop, behind the windows.
PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color fg: "#e8dde6"
    readonly property color dim: "#6e6470"
    readonly property string mono: "JetBrains Mono"

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property date now: new Date()
    property string uptime: "--"
    property string load: "--"
    property string host: "wired"
    property string user: "user"
    property int wlayer: 1

    function pad(n) { return String(n).padStart(2, "0") }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    P5.DataSource {
        id: sh; engine: "executable"
        connectedSources: ["cat /proc/uptime /proc/loadavg; hostname -s; id -un"]
        interval: 10000
        onNewData: (src, data) => {
            const l = String(data.stdout || "").trim().split("\n");
            const s = Math.floor(parseFloat(l[0]) || 0), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            root.uptime = (d ? d + "d " : "") + h + "h " + m + "m";
            root.load = (l[1] || "").split(" ").slice(0, 3).join(" ");
            root.host = (l[2] || "wired").trim(); root.user = (l[3] || "user").trim();
        }
    }

    // ── messages that surface from the wired now and then ──
    readonly property var msgs: [
        "present day, present time.",
        "no matter where you go, everyone's connected.",
        "close the world, open the next.",
        "and you don't seem to understand...",
        "hello, navi.",
        "you are not alone."
    ]
    property string msg: ""
    signal showMsg()
    property int msgIndex: -1
    Timer {
        interval: 45000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            let i; do { i = Math.floor(Math.random() * root.msgs.length) } while (i === root.msgIndex && root.msgs.length > 1);
            root.msgIndex = i; root.msg = root.msgs[i]; root.wlayer = 1 + Math.floor(Math.random() * 13);
            root.showMsg();
        }
    }

    fullRepresentation: Item {
        id: canvas
        anchors.fill: parent

        component T: Text {
            font.family: root.mono; font.pixelSize: 12; color: root.dim
            renderType: Text.NativeRendering
        }

        // scanlines over the wallpaper
        Canvas {
            anchors.fill: parent; opacity: 0.10
            onPaint: { const c = getContext("2d"); c.clearRect(0, 0, width, height); c.fillStyle = "#000";
                       for (let y = 0; y < height; y += 3) c.fillRect(0, y, width, 1) }
            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        }

        // top-left: protocol header
        Column {
            x: 34; y: 26; spacing: 3
            T { text: "+-- PROTOCOL 7 :: layer " + root.pad(root.wlayer) + " --+"; color: root.pink }
            T { text: "node    " + root.user + "@" + root.host }
            T { text: "link    connected"; color: root.dim }
        }

        // top-right: present day, present time
        Column {
            anchors { right: parent.right; rightMargin: 34 }
            y: 26; spacing: 3
            T { anchors.right: parent.right; text: "present day"; color: root.dim }
            T { anchors.right: parent.right; text: "present time  " + root.pad(root.now.getHours()) + ":" + root.pad(root.now.getMinutes()) + ":" + root.pad(root.now.getSeconds()); color: root.pink }
            T { anchors.right: parent.right; text: Qt.formatDate(root.now, "yyyy.MM.dd").toLowerCase() }
        }

        // bottom-left (uptime/load/host) lives in its own widget now: org.wired.pulse

        // bottom-right: tagline
        T {
            anchors { right: parent.right; rightMargin: 34; bottom: parent.bottom; bottomMargin: 26 }
            text: "let's all love lain"; color: root.dim; font.italic: true
        }

        // center message: types in, holds, glitches out
        T {
            id: m
            anchors.centerIn: parent
            anchors.verticalCenterOffset: parent.height * 0.38
            font.pixelSize: 16; color: root.light
            property int shown: 0
            text: root.msg.substring(0, shown) + (shown < root.msg.length && shown > 0 ? "_" : "")
            opacity: 0
            transform: Translate { id: jit }
            Connections { target: root; function onShowMsg() { msgAnim.restart() } }
            SequentialAnimation {
                id: msgAnim
                PropertyAction { target: m; property: "shown"; value: 0 }
                PropertyAction { target: m; property: "opacity"; value: 0.9 }
                NumberAnimation { target: m; property: "shown"; from: 0; to: root.msg.length; duration: root.msg.length * 55 }
                PauseAnimation { duration: 5000 }
                // short glitch before fading
                NumberAnimation { target: jit; property: "x"; to: 6; duration: 40 }
                NumberAnimation { target: jit; property: "x"; to: -4; duration: 40 }
                NumberAnimation { target: jit; property: "x"; to: 0; duration: 40 }
                NumberAnimation { target: m; property: "opacity"; to: 0; duration: 900 }
            }
        }
    }
}
