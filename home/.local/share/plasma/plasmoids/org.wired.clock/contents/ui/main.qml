import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color fg: "#e8dde6"
    readonly property color dim: "#6e6470"
    readonly property color dimPink: "#a8768f"
    readonly property string mono: "JetBrains Mono"
    readonly property var days: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
    readonly property var months: ["january","february","march","april","may","june","july","august","september","october","november","december"]

    property date now: new Date()
    property bool tick: true
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { root.now = new Date(); root.tick = !root.tick } }

    function pad(n) { return String(n).padStart(2, "0") }
    toolTipMainText: Qt.formatDateTime(now, "dddd, MMMM d yyyy")
    toolTipSubText: Qt.formatDateTime(now, "HH:mm:ss") + "  ·  click: calendar"

    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + 8
        Layout.preferredWidth: row.implicitWidth + 8
        Layout.fillHeight: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10
            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.days[root.now.getDay()] + " " + root.pad(root.now.getDate()) + "." + root.pad(root.now.getMonth() + 1)
                px: 2; on: root.dimPink
            }
            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.pad(root.now.getHours()) + (root.tick ? ":" : ";") + root.pad(root.now.getMinutes())
                px: 3; on: root.expanded || parent.parent.containsMouse ? root.light : root.pink
            }
        }
    }

    // ── calendario ascii ──
    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth()
    onExpandedChanged: if (expanded) { viewYear = now.getFullYear(); viewMonth = now.getMonth() }
    function shift(d) { let m = viewMonth + d, y = viewYear; if (m < 0) { m = 11; y-- } if (m > 11) { m = 0; y++ } viewMonth = m; viewYear = y }
    readonly property var cells: {
        const first = new Date(viewYear, viewMonth, 1);
        const offset = (first.getDay() + 6) % 7;            // semana empieza el lunes
        const count = new Date(viewYear, viewMonth + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < 42; i++) { const d = i - offset + 1; out.push(d >= 1 && d <= count ? d : 0) }
        return out;
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 290; Layout.preferredWidth: 290
        Layout.minimumHeight: col.implicitHeight + 24; Layout.preferredHeight: col.implicitHeight + 24
        TextMetrics { id: cw; font.family: root.mono; font.pixelSize: 13; text: "0" }
        ColumnLayout {
            id: col
            anchors { fill: parent; margins: 12 }
            spacing: 8
            PixelText {
                Layout.alignment: Qt.AlignHCenter
                text: root.pad(root.now.getHours()) + ":" + root.pad(root.now.getMinutes()) + ":" + root.pad(root.now.getSeconds())
                px: 4; on: root.pink
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "[<]"; font: cw.font; color: ml.containsMouse ? root.light : root.pink
                    MouseArea { id: ml; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: root.shift(-1) }
                }
                Text {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                    text: "-- " + root.months[root.viewMonth] + " " + root.viewYear + " --"
                    font: cw.font; color: root.fg
                }
                Text {
                    text: "[>]"; font: cw.font; color: mr.containsMouse ? root.light : root.pink
                    MouseArea { id: mr; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: root.shift(1) }
                }
            }
            Grid {
                Layout.alignment: Qt.AlignHCenter
                columns: 7; columnSpacing: 6; rowSpacing: 4
                Repeater {
                    model: ["mo", "tu", "we", "th", "fr", "sa", "su"]
                    Text { text: modelData; font: cw.font; color: root.dim; width: cw.advanceWidth * 3; horizontalAlignment: Text.AlignHCenter }
                }
                Repeater {
                    model: root.cells
                    Text {
                        readonly property bool today: modelData === root.now.getDate() && root.viewMonth === root.now.getMonth() && root.viewYear === root.now.getFullYear()
                        width: cw.advanceWidth * 3; horizontalAlignment: Text.AlignHCenter
                        text: modelData === 0 ? "" : (today ? "[" + modelData + "]" : String(modelData))
                        font.family: root.mono; font.pixelSize: 13; font.bold: today
                        color: today ? root.pink : (index % 7 >= 5 ? root.dimPink : root.fg)
                    }
                }
            }
            Text {
                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                text: "+-- " + Qt.formatDateTime(root.now, "dddd d").toLowerCase() + " --+"
                font: cw.font; color: root.dim
            }
        }
    }
}
