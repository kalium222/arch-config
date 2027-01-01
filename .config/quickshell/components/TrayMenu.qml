pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.theme

Item {
    id: root
    property var trayItem: null
    property real anchorX: 0
    property real anchorY: 0
    readonly property bool opened: stack.depth > 0
    visible: opened
    signal dismissed()

    function open(item, x, y) {
        trayItem = item;
        anchorX = x;
        anchorY = y;
        stack.push(page, { handle: item.menu, title: "" }, Controls.StackView.Immediate);
        forceActiveFocus();
    }
    function close() {
        if (!opened)
            return;
        stack.clear(Controls.StackView.Immediate);
        trayItem = null;
        dismissed();
    }
    function back() {
        if (stack.depth > 1)
            stack.pop(Controls.StackView.Immediate);
        else
            close();
    }
    onTrayItemChanged: {
        if (!trayItem)
            close();
    }

    // keyboard navigation
    Keys.onEscapePressed: back()
    Keys.onLeftPressed: back()
    Keys.onUpPressed: stack.currentItem.move(-1)
    Keys.onDownPressed: stack.currentItem.move(1)
    Keys.onRightPressed: stack.currentItem.activate(true)
    Keys.onReturnPressed: stack.currentItem.activate(false)
    Keys.onEnterPressed: stack.currentItem.activate(false)
    Keys.onSpacePressed: stack.currentItem.activate(false)

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.close()
        onWheel: event => event.accepted = true
    }
    Rectangle {
        width: Math.min(320, root.width - 24)
        height: Math.min(root.height - 24, (stack.currentItem?.implicitHeight ?? 0) + 16)
        x: Math.max(12, Math.min(root.width - width - 12, root.anchorX))
        y: Math.max(12, Math.min(root.height - height - 12, root.anchorY))
        color: "#fa16181c"
        border.color: "#24ffffff"
        radius: 14
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
        Controls.StackView {
            id: stack
            anchors.fill: parent
            anchors.margins: 8
        }
    }

    // keep parent menu handles open while browsing a submenu
    Component {
        id: page
        Item {
            id: level
            required property var handle
            required property string title
            implicitHeight: header.height + Math.max(34, opener.children.values.reduce(
                (height, entry) => height + (entry.isSeparator ? 9 : 34), 0
            ))
            QsMenuOpener {
                id: opener
                menu: level.handle
            }
            function move(step) {
                const entries = opener.children.values;
                let index = list.currentIndex;
                for (let i = 0; i < entries.length; ++i) {
                    index = (index + step + entries.length) % entries.length;
                    if (!entries[index].isSeparator && entries[index].enabled) {
                        list.currentIndex = index;
                        list.positionViewAtIndex(index, ListView.Contain);
                        return;
                    }
                }
                list.currentIndex = -1;
            }
            function activate(submenuOnly) {
                const entry = opener.children.values[list.currentIndex];
                if (!entry || entry.isSeparator || !entry.enabled)
                    return;
                if (entry.hasChildren)
                    stack.push(page, { handle: entry, title: entry.text || "Back" }, Controls.StackView.Immediate);
                else if (!submenuOnly) {
                    entry.triggered();
                    root.close();
                }
            }
            Label {
                id: header
                width: parent.width
                height: level.title ? 34 : 0
                visible: height > 0
                text: "‹   " + level.title
                color: Theme.glacier
                leftPadding: 10
                verticalAlignment: Text.AlignVCenter
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.back()
                }
            }
            ListView {
                id: list
                anchors.top: header.bottom
                anchors.bottom: parent.bottom
                width: parent.width
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: opener.children
                onCountChanged: {
                    const entry = opener.children.values[currentIndex];
                    if (!entry || entry.isSeparator || !entry.enabled) {
                        currentIndex = -1;
                        level.move(1);
                    }
                }
                delegate: TrayMenuItem {
                    required property int index
                    required property var modelData
                    entry: modelData
                    width: list.width
                    selected: ListView.isCurrentItem
                    onHovered: list.currentIndex = index
                    onActivated: {
                        list.currentIndex = index;
                        level.activate(false);
                    }
                }
            }
        }
    }
}
