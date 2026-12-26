import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5

// Desktop wallpaper: your image + scanlines + the wired overlay texts.
// Being the wallpaper, it sits under the desktop icons and never takes clicks.
// Positions are for 1920x1080 and scale with the screen.
WallpaperItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color dim: "#6e6470"
    readonly property string mono: "JetBrains Mono"
    readonly property real sx: width / 1920
    readonly property real sy: height / 1080

    property date now: new Date()
    property string uptime: "--"
    property string load: "--"
    property string host: "wired"
    property string user: "user"
    property int wlayer: 1
    function pad(n) { return String(n).padStart(2, "0") }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    P5.DataSource {
        engine: "executable"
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

    // messages that surface from the wired now and then
    readonly property var msgs: [
        "present day, present time.",
        "no matter where you go, everyone's connected.",
        "close the world, open the next.",
        "and you don't seem to understand...",
        "hello, navi.",
        "you are not alone."
    ]
    property string msg: ""
    property int msgIndex: -1
    Timer {
        interval: 45000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            let i; do { i = Math.floor(Math.random() * root.msgs.length) } while (i === root.msgIndex && root.msgs.length > 1);
            root.msgIndex = i; root.msg = root.msgs[i]; root.wlayer = 1 + Math.floor(Math.random() * 13);
            msgAnim.restart();
        }
    }

    component T: Text { font.family: root.mono; font.pixelSize: 12; color: root.dim; renderType: Text.NativeRendering }

    Rectangle { anchors.fill: parent; color: "#000000" }
    Image {
        anchors.fill: parent
        source: root.configuration.Image || ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: root.width; sourceSize.height: root.height
    }
    Canvas {   // scanlines over the wallpaper
        anchors.fill: parent; opacity: 0.10
        onPaint: { const c = getContext("2d"); c.clearRect(0, 0, width, height); c.fillStyle = "#000";
                   for (let y = 0; y < height; y += 3) c.fillRect(0, y, width, 1) }
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
    }

    // top-left: protocol header (right of the desktop icons)
    Column {
        x: 258 * root.sx; y: 72 * root.sy; spacing: 3
        T { text: "+-- PROTOCOL 7 :: layer " + root.pad(root.wlayer) + " --+"; color: root.pink }
        T { text: "node    " + root.user + "@" + root.host }
        T { text: "link    connected" }
    }

    // top-right: present day, present time
    Column {
        anchors { right: parent.right; rightMargin: 34 * root.sx }
        y: 72 * root.sy; spacing: 3
        T { anchors.right: parent.right; text: "present day" }
        T { anchors.right: parent.right; text: "present time  " + root.pad(root.now.getHours()) + ":" + root.pad(root.now.getMinutes()) + ":" + root.pad(root.now.getSeconds()); color: root.pink }
        T { anchors.right: parent.right; text: Qt.formatDate(root.now, "yyyy.MM.dd").toLowerCase() }
    }

    // bottom-left: system pulse
    Column {
        anchors { left: parent.left; leftMargin: 34 * root.sx; bottom: parent.bottom; bottomMargin: 84 * root.sy }
        spacing: 3
        T { text: "uptime  " + root.uptime }
        T { text: "load    " + root.load }
        T { text: "+-- wired://" + root.host + " --+"; color: root.pink }
    }

    // bottom-right: tagline
    T {
        anchors { right: parent.right; rightMargin: 34 * root.sx; bottom: parent.bottom; bottomMargin: 84 * root.sy }
        text: "let's all love lain"; font.italic: true
    }

    // message: types in, holds, glitches out
    T {
        id: m
        x: 1072 * root.sx - width / 2; y: 905 * root.sy - height / 2
        font.pixelSize: 16; color: root.light
        property int shown: 0
        text: root.msg.substring(0, shown) + (shown < root.msg.length && shown > 0 ? "_" : "")
        opacity: 0
        transform: Translate { id: jit }
        SequentialAnimation {
            id: msgAnim
            PropertyAction { target: m; property: "shown"; value: 0 }
            PropertyAction { target: m; property: "opacity"; value: 0.9 }
            NumberAnimation { target: m; property: "shown"; from: 0; to: root.msg.length; duration: root.msg.length * 55 }
            PauseAnimation { duration: 5000 }
            NumberAnimation { target: jit; property: "x"; to: 6; duration: 40 }
            NumberAnimation { target: jit; property: "x"; to: -4; duration: 40 }
            NumberAnimation { target: jit; property: "x"; to: 0; duration: 40 }
            NumberAnimation { target: m; property: "opacity"; to: 0; duration: 900 }
        }
    }
}
