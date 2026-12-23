import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root
    readonly property color pink: "#f5a9c8"
    readonly property color hotPink: "#ffc4dc"
    readonly property color hot:  "#e0607e"
    readonly property color fg:   "#e8dde6"
    readonly property color dim:  "#6e6470"
    readonly property string mono: "JetBrains Mono"
    preferredRepresentation: fullRepresentation

    // nombres cortos para apps con nombre largo
    readonly property var alias: ({
        "visual studio code": "code", "code": "code",
        "system settings": "settings", "configuración del sistema": "settings", "preferencias del sistema": "settings",
        "tidal hifi": "tidal", "tidal-hifi": "tidal", "tidal hi-fi": "tidal", "zapzap": "whatsapp",
        "mozilla firefox": "firefox", "firefox": "firefox"
    })
    function shortName(n) {
        const s = (n || "?").toLowerCase().trim();
        if (alias[s]) return alias[s];
        const w = s.split(/\s+/);
        return (w.length > 1 && s.length > 11 ? w[0] : s).replace(/\s+/g, "-").slice(0, 12);
    }

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: ai }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupApplications
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: false
        launchInPlace: true
        hideActivatedLaunchers: true
        filterByVirtualDesktop: true
        virtualDesktop: vdi.currentDesktop
        filterByActivity: true
        activity: ai.currentActivity
        launcherList: Plasmoid.configuration.launchers
    }

    fullRepresentation: RowLayout {
        spacing: 0
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.fillHeight: true

        Text { text: "[ "; color: root.dim; font.family: root.mono; font.pixelSize: 12 }
        Repeater {
            model: tasks
            delegate: Item {
                id: item
                required property int index
                required property var model
                readonly property bool running: model.IsWindow === true || (model.ChildCount || 0) > 0
                readonly property bool active: model.IsActive === true
                readonly property bool urgent: model.IsDemandingAttention === true
                readonly property int count: model.ChildCount || (running ? 1 : 0)
                implicitWidth: itemRow.implicitWidth
                implicitHeight: itemRow.implicitHeight
                Row {
                id: itemRow
                spacing: 0
                Text {
                    visible: item.index > 0
                    text: "  "
                    font.family: root.mono; font.pixelSize: 12
                }
                Text {
                    id: label
                    text: (item.active ? ">" : "") + root.shortName(item.model.AppName || item.model.display)
                          + (item.active ? "<" : "")
                    color: item.urgent ? root.hot
                         : item.active ? root.pink
                         : ma.containsMouse ? root.hotPink
                         : item.running ? root.fg : root.dim
                    font.family: root.mono; font.pixelSize: 12; font.bold: item.active
                    Rectangle {   // subrayado ascii para apps abiertas
                        visible: item.running && !item.active
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: -3 }
                        height: 1; color: root.pink; opacity: 0.55
                    }
                }
                Text {
                    visible: item.count > 1
                    text: ":" + item.count
                    color: root.dim; font.family: root.mono; font.pixelSize: 11
                }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent; hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        const idx = tasks.makeModelIndex(item.index);
                        if (m.button === Qt.MiddleButton) tasks.requestNewInstance(idx);
                        else if (item.active && item.count === 1) tasks.requestToggleMinimized(idx);
                        else tasks.requestActivate(idx);
                    }
                }
            }
        }
        Text { text: " ]"; color: root.dim; font.family: root.mono; font.pixelSize: 12 }
    }
}
