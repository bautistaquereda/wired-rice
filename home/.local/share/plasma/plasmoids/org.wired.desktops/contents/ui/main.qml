import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
import org.kde.taskmanager as TaskManager

// [■ □] desk 1  — one box per virtual desktop, current one filled pink
PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color light: "#ffc4dc"
    readonly property color fg: "#e8dde6"
    readonly property color dim: "#6e6470"
    readonly property string mono: "JetBrains Mono"

    preferredRepresentation: compactRepresentation
    toolTipMainText: "desktops"
    toolTipSubText: "click: switch · wheel: next / previous"

    TaskManager.VirtualDesktopInfo { id: vdi }
    readonly property var ids: vdi.desktopIds
    readonly property int cur: Math.max(0, ids.indexOf(vdi.currentDesktop))

    P5.DataSource { id: sh; engine: "executable"; onNewData: (s) => disconnectSource(s) }
    function go(i) {
        const n = ids.length; if (n < 2) return;
        i = ((i % n) + n) % n;
        sh.connectSource("qdbus-qt6 org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.Set "
                         + "org.kde.KWin.VirtualDesktopManager current " + ids[i]);
    }
    function label(i) {
        const nm = String(vdi.desktopNames[i] || "").toLowerCase();
        return nm.replace(/^desktop\s*/, "desk ") || ("desk " + (i + 1));
    }

    compactRepresentation: MouseArea {
        id: ma
        Layout.minimumWidth: row.implicitWidth + 10
        Layout.preferredWidth: row.implicitWidth + 10
        Layout.fillHeight: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.go(root.cur + 1)
        onWheel: (w) => root.go(root.cur + (w.angleDelta.y < 0 ? 1 : -1))

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Text { text: "["; color: root.dim; font.family: root.mono; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            Row {
                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: root.ids.length
                    Rectangle {
                        readonly property bool on: index === root.cur
                        width: 13; height: 9
                        color: on ? root.pink : "transparent"
                        border.width: 1
                        border.color: on ? root.pink : (bm.containsMouse ? root.light : root.dim)
                        MouseArea { id: bm; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor; onClicked: root.go(index) }
                    }
                }
            }
            Text { text: "]"; color: root.dim; font.family: root.mono; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            Text {
                text: root.label(root.cur)
                color: ma.containsMouse ? root.light : root.pink
                font.family: root.mono; font.pixelSize: 12
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    fullRepresentation: compactRepresentation
}
