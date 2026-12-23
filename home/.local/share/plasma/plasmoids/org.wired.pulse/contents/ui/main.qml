import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5

// bottom-left corner of the desktop: system pulse (split out of the wired overlay)
PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color dim: "#6e6470"
    readonly property string mono: "JetBrains Mono"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string uptime: "--"
    property string load: "--"
    property string host: "wired"

    P5.DataSource {
        engine: "executable"
        connectedSources: ["cat /proc/uptime /proc/loadavg; hostname -s"]
        interval: 10000
        onNewData: (src, data) => {
            const l = String(data.stdout || "").trim().split("\n");
            const s = Math.floor(parseFloat(l[0]) || 0), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            root.uptime = (d ? d + "d " : "") + h + "h " + m + "m";
            root.load = (l[1] || "").split(" ").slice(0, 3).join(" ");
            root.host = (l[2] || "wired").trim();
        }
    }

    fullRepresentation: Item {
        anchors.fill: parent
        component T: Text { font.family: root.mono; font.pixelSize: 12; color: root.dim; renderType: Text.NativeRendering }
        Column {
            anchors { left: parent.left; leftMargin: 2; bottom: parent.bottom; bottomMargin: 26 }   // same 34px / 26px margins as the other corners
            spacing: 3
            T { text: "uptime  " + root.uptime }
            T { text: "load    " + root.load }
            T { text: "+-- wired://" + root.host + " --+"; color: root.pink }
        }
    }
}
