pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Item {
    id: root
    // theme parameter
    required property Metrics metrics
    // ui state
    property alias query: input.text
    property int selected: 0
    required property bool opened
    required property bool blocked
    implicitWidth: metrics.launcherWidth
    implicitHeight: metrics.inputHeight + 12 + pageSize * metrics.rowHeight + 32
    enabled: opened && !blocked

    // entry list states
    readonly property var entries: DesktopEntries.applications.values
    readonly property int pageSize: Theme.pageSize
    readonly property int page: Math.floor(selected / pageSize)
    readonly property var filteredEntries: {
        const key = query.toLocaleLowerCase();
        return key ? entries.filter(e => e.name.toLocaleLowerCase().includes(key)) : entries;
    }
    onFilteredEntriesChanged: selected = 0
    readonly property var column: filteredEntries.slice(page * pageSize, (page + 1) * pageSize)

    signal launch(var entry)
    signal back
    function move(delta) {
        selected = Math.max(0, Math.min(filteredEntries.length - 1, selected + delta));
    }
    function forceInput() {
        input.forceActiveFocus();
    }
    function reset() {
        input.clear();
        selected = 0;
        input.forceActiveFocus();
    }

    // search box
    Rectangle {
        width: parent.width
        height: root.metrics.inputHeight
        radius: 18
        color: "#bf16181c"
        border.color: "#14ffffff"
        Icon {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.search
            size: root.metrics.statusIcon
            color: Theme.glacier
        }
        Label {
            anchors.fill: input
            visible: !input.text && !input.preeditText
            text: "Search applications"
            font.pixelSize: root.metrics.inputFont
            opacity: 0.52
            verticalAlignment: Text.AlignVCenter
        }
        TextInput {
            id: input
            objectName: "search"
            x: 64
            width: parent.width - x - 18
            height: root.metrics.inputHeight
            clip: true
            focus: true
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.ink
            selectionColor: Theme.glacier
            selectedTextColor: Theme.graphite
            font.family: Theme.family
            font.pixelSize: root.metrics.inputFont
            cursorDelegate: Rectangle {
                width: 2
                color: Theme.glacier
            }
            Keys.onPressed: event => {
                if (input.inputMethodComposing)
                    return;
                switch (event.key) {
                // next/prev
                case Qt.Key_Tab:
                case Qt.Key_Down:
                    console.log(`${Quickshell.iconPath(root.filteredEntries[root.selected].icon)}`)
                    root.move(1);
                    break;
                case Qt.Key_Backtab:
                case Qt.Key_Up:
                    root.move(-1);
                    break;
                // page+/-
                case Qt.Key_Equal:
                    if (!(event.modifiers === Qt.ControlModifier))
                        return;
                    root.move(root.pageSize);
                    break;
                case Qt.Key_Minus:
                    if (!(event.modifiers === Qt.ControlModifier))
                        return;
                    root.move(-root.pageSize);
                    break;
                case Qt.Key_PageDown:
                    root.move(root.pageSize);
                    break;
                case Qt.Key_PageUp:
                    root.move(-root.pageSize);
                    break;
                // launch app
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (!event.isAutoRepeat && root.filteredEntries.length)
                        root.launch(root.filteredEntries[root.selected]);
                    break;
                // quit
                case Qt.Key_Escape:
                    root.back();
                    break;
                default:
                    return;
                }
                event.accepted = true;
            }
        }
    }

    // entry list
    Item {
        y: root.metrics.inputHeight + 12
        width: parent.width
        height: root.pageSize * root.metrics.rowHeight
        // selected entry highlight background
        // animation on y
        Rectangle {
            width: parent.width
            height: root.metrics.rowHeight
            radius: 12
            visible: root.filteredEntries.length > 0
            color: "#26a3bce5"
            y: (root.selected % root.pageSize) * root.metrics.rowHeight
            Behavior on y {
                NumberAnimation {
                    duration: Theme.hover
                    easing.type: Easing.OutCubic
                }
            }
        }
        Label {
            anchors.centerIn: parent
            visible: !root.filteredEntries.length
            text: "No matching applications"
            opacity: 0.7
        }
        Repeater {
            model: root.column
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: parent.width
                height: root.metrics.rowHeight
                y: index * height
                radius: 12
                color: hover.hovered ? "#0fffffff" : "transparent"
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.hover
                    }
                }
                Image {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    source: Quickshell.iconPath(row.modelData.icon)
                    sourceSize: Qt.size(width * root.metrics.factor, height * root.metrics.factor)
                    width: root.metrics.appIcon
                    height: width
                    fillMode: Image.PreserveAspectFit
                }
                Label {
                    x: 64
                    width: parent.width - x - 16
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: root.metrics.bodyFont
                    text: row.modelData.name
                    color: root.selected % root.pageSize === row.index ? Theme.glacier : Theme.ink
                }
                HoverHandler {
                    id: hover
                }
                TapHandler {
                    onTapped: root.launch(row.modelData)
                }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                root.move(event.angleDelta.y < 0 ? root.pageSize : -root.pageSize)
            }
        }
    }

    // entry list page identifier
    Label {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.bottom: parent.bottom
        visible: root.filteredEntries.length > 0
        font.pixelSize: 14
        opacity: 0.65
        text: (root.page + 1) + "  /  " + Math.ceil(root.filteredEntries.length / root.pageSize)
    }
}
