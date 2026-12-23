import QtQuick
import org.kde.plasma.plasmoid

// Login screen background: your wallpaper, dimmed, with scanlines,
// a big block clock (same style as the desk 2 clock) and wired texts.
WallpaperItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color fg: "#e8dde6"
    readonly property color dim: "#8a7f8c"
    readonly property string mono: "JetBrains Mono"
    property date now: new Date()
    property bool tick: true
    function pad(n) { return String(n).padStart(2, "0") }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { root.now = new Date(); root.tick = !root.tick } }

    Rectangle { anchors.fill: parent; color: "#0b0a0f" }
    Image {
        anchors.fill: parent
        source: root.configuration.Image || ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: 0.55
    }
    Canvas {   // scanlines
        anchors.fill: parent; opacity: 0.18
        onPaint: { const c = getContext("2d"); c.clearRect(0, 0, width, height); c.fillStyle = "#000";
                   for (let y = 0; y < height; y += 3) c.fillRect(0, y, width, 1) }
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
    }

    // ── 7-segment block clock ──
    component Digit: Item {
        property string ch: "0"
        property real s: 9          // stroke
        width: s * 7; height: s * 13
        readonly property var segs: ({ "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
            "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg" })[ch] || ""
        Rectangle { visible: parent.segs.indexOf("a") >= 0; x: 0; y: 0; width: parent.width; height: parent.s; color: root.pink }
        Rectangle { visible: parent.segs.indexOf("g") >= 0; x: 0; y: (parent.height - parent.s) / 2; width: parent.width; height: parent.s; color: root.pink }
        Rectangle { visible: parent.segs.indexOf("d") >= 0; x: 0; y: parent.height - parent.s; width: parent.width; height: parent.s; color: root.pink }
        Rectangle { visible: parent.segs.indexOf("f") >= 0; x: 0; y: 0; width: parent.s; height: (parent.height + parent.s) / 2; color: root.pink }
        Rectangle { visible: parent.segs.indexOf("b") >= 0; x: parent.width - parent.s; y: 0; width: parent.s; height: (parent.height + parent.s) / 2; color: root.pink }
        Rectangle { visible: parent.segs.indexOf("e") >= 0; x: 0; y: (parent.height - parent.s) / 2; width: parent.s; height: (parent.height + parent.s) / 2; color: root.pink }
        Rectangle { visible: parent.segs.indexOf("c") >= 0; x: parent.width - parent.s; y: (parent.height - parent.s) / 2; width: parent.s; height: (parent.height + parent.s) / 2; color: root.pink }
    }

    Column {
        id: clockBlock
        x: parent.width * 0.06; y: parent.height * 0.12
        spacing: 18
        Text { text: "+-- PROTOCOL 7 :: login --+"; color: root.pink; font.family: root.mono; font.pixelSize: 14 }
        Row {
            spacing: 22
            readonly property string hh: root.pad(root.now.getHours())
            readonly property string mm: root.pad(root.now.getMinutes())
            Digit { ch: parent.hh[0] } Digit { ch: parent.hh[1] }
            Item { width: 9; height: 117
                Rectangle { y: 30; width: 9; height: 9; color: root.pink; opacity: root.tick ? 1 : 0.15 }
                Rectangle { y: 78; width: 9; height: 9; color: root.pink; opacity: root.tick ? 1 : 0.15 } }
            Digit { ch: parent.mm[0] } Digit { ch: parent.mm[1] }
        }
        Text { text: "-- " + Qt.formatDate(root.now, "dddd, MMMM d").toLowerCase() + " :: " + root.pad(root.now.getSeconds()) + "s --"
               color: root.fg; font.family: root.mono; font.pixelSize: 16 }
    }

    Column {
        anchors { left: clockBlock.left; bottom: parent.bottom; bottomMargin: parent.height * 0.08 }
        spacing: 4
        Text { text: "present day,"; color: root.dim; font.family: root.mono; font.pixelSize: 14 }
        Text { text: "present time."; color: root.light; font.family: root.mono; font.pixelSize: 14 }
    }
    Text {
        anchors { right: parent.right; rightMargin: parent.width * 0.04; bottom: parent.bottom; bottomMargin: parent.height * 0.08 }
        text: "let's all love lain"; color: root.dim; font.family: root.mono; font.pixelSize: 13; font.italic: true
    }
}
