import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    id: root
    // ── paleta wired pastel ──
    readonly property color pink: "#f5a9c8"
    readonly property color hot:  "#ffc4dc"
    readonly property color fg:   "#e8dde6"
    readonly property color dim:  "#6e6470"
    readonly property color bg:   "#0b0a0f"
    readonly property string mono: "JetBrains Mono"

    Mpris.Mpris2Model { id: mpris }

    // ── selección propia del reproductor: el que está sonando gana ──
    Instantiator {
        id: players
        model: mpris
        delegate: QtObject {
            property var c: model.container
            property bool mux: model.isMultiplexer === true
        }
        onObjectAdded: root.pick()
        onObjectRemoved: root.pick()
    }
    property var active: null
    function pick() {
        let alive = false, playing = null, any = null;
        for (let i = 0; i < players.count; i++) {
            const o = players.objectAt(i);
            if (!o || o.mux || !o.c) continue;
            if (!any) any = o.c;
            if (o.c === active) alive = true;
            if (!playing && o.c.playbackStatus === Mpris.PlaybackStatus.Playing) playing = o.c;
        }
        // si el activo actual sigue sonando no se cambia; si no, el que esté sonando; si nadie, el último usado
        if (alive && active.playbackStatus === Mpris.PlaybackStatus.Playing) return;
        if (playing) active = playing;
        else if (!alive) active = any;
    }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.pick() }
    readonly property var player: active || mpris.currentPlayer
    readonly property bool hasTrack: !!player && !!player.track
    readonly property bool playing: !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property real lengthUs: hasTrack ? player.length : 0
    readonly property real posUs: hasTrack ? player.position : 0
    readonly property real progress: lengthUs > 0 ? Math.max(0, Math.min(1, posUs / lengthUs)) : 0
    readonly property bool hasVolume: !!player && player.volume >= 0
    readonly property real volume: hasVolume ? player.volume : 0

    function mmss(us) {
        if (!(us > 0)) return "--:--";
        const s = Math.floor(us / 1e6), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60);
        const mm = String(m).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0");
        return h > 0 ? h + ":" + mm : mm;
    }
    // anterior: si pasaron >3 s reinicia la canción, si no va a la anterior
    function prevOrRestart() {
        if (!player) return;
        if (player.canSeek && posUs > 3e6) player.position = 0; else player.Previous();
    }
    TaskManager.TasksModel {
        id: tasks
        filterByVirtualDesktop: false; filterByActivity: false; filterByScreen: false; filterMinimized: false
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    // bring the player's window to front (switches desktop if needed)
    function raisePlayer() {
        if (!player) return;
        const keys = [String(player.desktopEntry || ""), String(player.identity || "").split(" ")[0]]
                     .map(k => k.toLowerCase()).filter(k => k.length > 1);
        for (let i = 0; i < tasks.count; i++) {
            const idx = tasks.makeModelIndex(i);
            if (tasks.data(idx, TaskManager.AbstractTasksModel.IsLauncher)) continue;
            const app = String(tasks.data(idx, TaskManager.AbstractTasksModel.AppId) || "").toLowerCase();
            const nm = String(tasks.data(idx, TaskManager.AbstractTasksModel.AppName) || "").toLowerCase();
            if (keys.some(k => app.indexOf(k) >= 0 || nm.indexOf(k) >= 0)) {
                tasks.requestActivate(idx); root.expanded = false; return;
            }
        }
        if (player.canRaise) { player.Raise(); root.expanded = false; }
    }
    function setVol(v) { if (hasVolume) player.volume = Math.max(0, Math.min(1, v)); }

    toolTipMainText: hasTrack ? player.track : "nothing playing"
    toolTipSubText: hasTrack ? (player.artist || "") + "\nclick: controls · wheel: volume · middle click: play/pause" : ""

    Timer {
        interval: 1000; repeat: true; running: root.playing
        onTriggered: if (root.player && typeof root.player.updatePosition === "function") root.player.updatePosition()
    }

    TextMetrics { id: cw; font.family: root.mono; font.pixelSize: 12; text: "=" }

    // ── botón de texto [xx] ──
    component AsciiButton: Text {
        id: btn
        signal activated()
        property bool enabledBtn: root.hasTrack
        font.family: root.mono; font.pixelSize: 15; font.bold: ma.containsMouse
        color: !enabledBtn ? root.dim : (ma.pressed ? root.fg : (ma.containsMouse ? root.hot : root.pink))
        MouseArea { id: ma; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
            cursorShape: btn.enabledBtn ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (btn.enabledBtn) btn.activated() }
    }
    // ── barra de texto [====>----] que se puede clickear/arrastrar ──
    component AsciiBar: Item {
        id: ab
        property real value: 0
        property string full: "="
        property string head: ">"
        property string empty: "-"
        property bool active: true
        signal picked(real v)
        signal scrolled(int dir)
        implicitHeight: cw.height
        readonly property int slots: Math.max(4, Math.floor(width / cw.advanceWidth) - 2)
        readonly property int filled: Math.round(value * slots)
        Row {
            Text { text: "["; color: root.dim; font: cw.font }
            Text { text: ab.filled > 0 ? ab.full.repeat(ab.filled - (ab.head ? 1 : 0)) + ab.head : ""; color: ab.active ? root.pink : root.dim; font: cw.font }
            Text { text: ab.empty.repeat(ab.slots - ab.filled); color: root.dim; font: cw.font }
            Text { text: "]"; color: root.dim; font: cw.font }
        }
        MouseArea {
            anchors.fill: parent; enabled: ab.active
            cursorShape: Qt.PointingHandCursor
            function pick(x) { ab.picked(Math.max(0, Math.min(1, (x - cw.advanceWidth) / (ab.slots * cw.advanceWidth)))) }
            onPressed: (m) => pick(m.x)
            onPositionChanged: (m) => { if (pressed) pick(m.x) }
            onWheel: (w) => ab.scrolled(w.angleDelta.y > 0 ? 1 : -1)
        }
    }

    // ── en la barra: [>] artista :: canción ──
    compactRepresentation: Item {
        readonly property int maxW: 260
        Layout.minimumWidth: Math.min(row.implicitWidth, maxW)
        Layout.preferredWidth: Math.min(row.implicitWidth, maxW)
        Layout.maximumWidth: maxW
        Layout.fillHeight: true
        RowLayout {
            id: row
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; spacing: 6
            Text {
                text: !root.hasTrack ? "[ ]" : (root.playing ? "[>]" : "[=]")
                color: root.hasTrack ? root.pink : root.dim
                font.family: root.mono; font.pixelSize: 12; font.bold: true
            }
            // marquee: static when it fits, otherwise waits and scrolls left in a seamless loop
            Item {
                id: marq
                Layout.fillWidth: true
                implicitWidth: lab.implicitWidth
                implicitHeight: lab.implicitHeight
                clip: true
                readonly property string txt: root.hasTrack ? ((root.player.artist ? root.player.artist.toLowerCase() + " :: " : "") + root.player.track.toLowerCase())
                                                            : "-- no signal --"
                readonly property color col: root.hasTrack ? (root.expanded ? root.hot : root.fg) : root.dim
                readonly property bool overflow: lab.implicitWidth > width + 1
                readonly property real cycle: tail.implicitWidth      // gap + text: one full turn
                property real off: 0
                onTxtChanged: { off = 0; if (overflow) scroll.restart() }
                onOverflowChanged: { off = 0; if (overflow) scroll.restart(); else scroll.stop() }
                Component.onCompleted: if (overflow) scroll.start()
                Text {
                    id: lab
                    x: -marq.off
                    anchors.verticalCenter: parent.verticalCenter
                    text: marq.txt; color: marq.col
                    font.family: root.mono; font.pixelSize: 12
                }
                Text {
                    id: tail
                    visible: marq.overflow
                    x: lab.x + lab.implicitWidth
                    anchors.verticalCenter: parent.verticalCenter
                    text: "   ~   " + marq.txt; color: marq.col
                    font.family: root.mono; font.pixelSize: 12
                }
                SequentialAnimation {
                    id: scroll
                    loops: Animation.Infinite
                    PauseAnimation { duration: 2500 }
                    NumberAnimation { target: marq; property: "off"; from: 0; to: marq.cycle; duration: marq.cycle * 1000 / 35 }   // ~35 px/s
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: (m) => { if (m.button === Qt.MiddleButton) { if (root.player) root.player.PlayPause() } else root.expanded = !root.expanded }
            onWheel: (w) => root.setVol(root.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    // ── popup ──
    fullRepresentation: Item {
        Layout.minimumWidth: 380; Layout.preferredWidth: 380; Layout.maximumWidth: 380
        Layout.minimumHeight: col.implicitHeight + 28; Layout.preferredHeight: col.implicitHeight + 28

        ColumnLayout {
            id: col
            anchors { fill: parent; margins: 14 }
            spacing: 12

            // +-- now_playing --------- spotify --+
            RowLayout {
                Layout.fillWidth: true; spacing: 0
                Text { text: "+-- "; color: root.dim; font: cw.font }
                Text { text: "now_playing"; color: root.pink; font: cw.font }
                Text { Layout.fillWidth: true; clip: true; text: " " + "-".repeat(80); color: root.dim; font: cw.font }
                Text { text: " "; font: cw.font }
                Text {
                    text: "[" + (root.player && root.player.identity ? root.player.identity.split(" ")[0].toLowerCase() : "null") + "]"
                    color: pm.containsMouse && root.player ? root.hot : root.pink; font: cw.font
                    MouseArea { id: pm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                cursorShape: root.player ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: root.raisePlayer() }
                }
                Text { text: " --+"; color: root.dim; font: cw.font }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 14
                // carátula pixelada con scanlines
                Item {
                    Layout.preferredWidth: 104; Layout.preferredHeight: 104
                    Rectangle { anchors.fill: parent; color: "#14121a" }
                    Image {
                        id: art
                        anchors { fill: parent; margins: 2 }
                        source: root.hasTrack ? (root.player.artUrl || "") : ""
                        sourceSize.width: 50; sourceSize.height: 50
                        smooth: false; fillMode: Image.PreserveAspectCrop
                        asynchronous: true; cache: true
                        visible: status === Image.Ready
                    }
                    Column {
                        anchors { fill: parent; margins: 2 } clip: true; visible: art.visible
                        Repeater { model: 34; Rectangle { width: 100; height: 3; color: "transparent"
                            Rectangle { width: parent.width; height: 1; color: root.bg; opacity: 0.5 } } }
                    }
                    Text {
                        anchors.centerIn: parent; visible: !art.visible
                        horizontalAlignment: Text.AlignHCenter
                        text: "  .----.  \n  | ?? |  \n  '----'  \n  no art  "
                        color: root.dim; font.family: root.mono; font.pixelSize: 11
                    }
                    // esquinas ascii
                    Text { text: "+"; color: root.pink; font: cw.font; x: -3; y: -8 }
                    Text { text: "+"; color: root.pink; font: cw.font; anchors.right: parent.right; anchors.rightMargin: -4; y: -8 }
                    Text { text: "+"; color: root.pink; font: cw.font; x: -3; anchors.bottom: parent.bottom; anchors.bottomMargin: -9 }
                    Text { text: "+"; color: root.pink; font: cw.font; anchors.right: parent.right; anchors.rightMargin: -4; anchors.bottom: parent.bottom; anchors.bottomMargin: -9 }
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 3
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; font.family: root.mono; font.pixelSize: 14; font.bold: true
                        text: root.hasTrack ? root.player.track.toLowerCase() : "-- no signal --"
                        color: root.hasTrack ? root.fg : root.dim }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; font: cw.font
                        text: root.hasTrack && root.player.artist ? "> " + root.player.artist.toLowerCase() : ""
                        color: root.pink }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; font: cw.font
                        text: root.hasTrack && root.player.album ? "# " + root.player.album.toLowerCase() : ""
                        color: root.dim }
                    Item { Layout.fillHeight: true }
                    Text { font: cw.font; color: root.dim
                        text: root.hasTrack ? (root.playing ? "status: playing" : "status: paused") : "status: offline" }
                }
            }

            // 01:23 [=====>------] 04:51
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Text { text: root.mmss(root.posUs); color: root.fg; font: cw.font }
                AsciiBar {
                    Layout.fillWidth: true
                    value: root.progress
                    active: root.hasTrack && root.player.canSeek && root.lengthUs > 0
                    onPicked: (v) => root.player.position = v * root.lengthUs
                }
                Text { text: root.mmss(root.lengthUs); color: root.dim; font: cw.font }
            }

            // [|<]   [ > ]   [>|]
            RowLayout {
                Layout.alignment: Qt.AlignHCenter; spacing: 30
                AsciiButton { text: "[|<]"; onActivated: root.prevOrRestart() }
                AsciiButton { text: root.playing ? "[ || ]" : "[ >  ]"; font.pixelSize: 18; onActivated: root.player.PlayPause() }
                AsciiButton { text: "[>|]"; enabledBtn: root.hasTrack && root.player.canGoNext; onActivated: root.player.Next() }
            }

            // vol [#######.....] 70%
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Text { text: "vol"; color: root.dim; font: cw.font }
                AsciiBar {
                    Layout.fillWidth: true
                    value: root.volume; full: "#"; head: ""; empty: "."
                    active: root.hasVolume
                    onPicked: (v) => root.setVol(v)
                    onScrolled: (d) => root.setVol(root.volume + d * 0.05)
                }
                Text { text: root.hasVolume ? String(Math.round(root.volume * 100)).padStart(3, " ") + "%" : " n/a"; color: root.fg; font: cw.font }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 0
                Text { text: "+"; color: root.dim; font: cw.font }
                Text { Layout.fillWidth: true; clip: true; text: "-".repeat(80); color: root.dim; font: cw.font }
                Text { text: "+"; color: root.dim; font: cw.font }
            }
        }
    }
}
