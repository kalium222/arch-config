//@ pragma IconTheme Papirus
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.components
import qs.views
import qs.services

ShellRoot {
    id: root
    property bool opened: false

    // set monitor, reset window state, control `opened`
    function toggle() {
        if (opened) {
            opened = false;
            return;
        }
        const monitor = Hyprland.focusedMonitor;
        const target = Quickshell.screens.find(s => s.name === monitor?.name);
        if (target)
            overlayWindow.screen = target;
        view.clearPopup();
        launcher.reset();
        opened = true;
    }
    function run(command) {
        root.opened = false;
        Quickshell.execDetached(command);
    }
    IpcHandler {
        target: "center"
        function toggle(): void {
            root.toggle();
        }
        function close(): void {
            root.opened = false;
        }
    }

    NotificationToast {}
    onOpenedChanged: {
        if (!opened)
            trayMenu.close();
    }

    PanelWindow {
        id: overlayWindow
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: shade.opacity > 0.001
        WlrLayershell.namespace: "quickshell-center"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            id: shade
            anchors.fill: parent
            color: "#6616181c"
            enabled: root.opened
            opacity: root.opened ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: root.opened ? Theme.enter : Theme.leave
                    easing.type: root.opened ? Easing.OutCubic : Easing.InCubic
                }
            }
            Metrics {
                id: sizing
                screenWidth: shade.width
                screenHeight: shade.height
            }
            MouseArea {
                anchors.fill: parent
                onClicked: view.back()
            }
            Item {
                id: view
                anchors.centerIn: parent
                width: sizing.layoutWidth / scale
                height: sizing.layoutHeight / scale
                scale: sizing.factor

                property string popup: ""
                property var lines: []
                property real px: 0
                property real py: 0
                property int pending: -1
                readonly property var actions: [
                    {
                        name: "Lock",
                        cmd: ["hyprlock"]
                    },
                    {
                        name: "Suspend",
                        cmd: ["systemctl", "suspend"]
                    },
                    {
                        name: "Log out",
                        cmd: ["hyprctl", "dispatch", "exit"]
                    },
                    {
                        name: "Restart",
                        cmd: ["systemctl", "reboot"]
                    },
                    {
                        name: "Shut down",
                        cmd: ["systemctl", "poweroff"]
                    }
                ]
                function clearPopup() {
                    pending = -1;
                    popup = "";
                    launcher.forceInput();
                }
                function back() {
                    if (pending >= 0)
                        pending = -1;
                    else if (popup)
                        clearPopup();
                    else
                        root.opened = false;
                }
                function show(title, names, x, y) {
                    pending = -1;
                    lines = names;
                    px = x;
                    py = y;
                    popup = title;
                    dialog.forceActiveFocus();
                }
                Hud {
                    id: hud
                    anchors.fill: parent
                    metrics: sizing
                    enabled: !view.popup && !trayMenu.opened
                    opened: root.opened
                    panel: overlayWindow
                    searching: launcher.query.length > 0
                    onRun: command => root.run(command)
                    onShowList: (heading, anchorX, anchorY) => {
                        view.show(heading, [], anchorX, anchorY);
                        view.lines = Qt.binding(() => Activities.sources(heading));
                    }
                    onSession: view.show("Session", [], view.width / 2, view.height / 2)
                    onShowMenu: (item, x, y) => trayMenu.open(item, x, y)
                }
                Launcher {
                    id: launcher
                    metrics: sizing
                    opened: root.opened
                    blocked: !!view.popup || trayMenu.opened
                    visible: opacity > 0.001
                    opacity: view.popup === "Session" ? 0 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (parent.height - height) / 2 + parent.height * 0.025 + (root.opened ? 0 : 8)
                    Behavior on y {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                    onBack: view.back()
                    onLaunch: entry => {
                        root.opened = false;
                        entry.execute();
                    }
                }

                Rectangle {
                    id: dialog
                    readonly property bool session: view.popup === "Session"
                    width: Math.min(300, view.width - 24)
                    height: Math.min(body.implicitHeight + 32, view.height - 24)
                    x: Math.max(12, Math.min(view.width - width - 12, view.px - width / 2))
                    y: Math.max(12, Math.min(view.height - height - 12, view.py - (session ? height / 2 : height + 22))) + 6 * (1 - opacity)
                    radius: 16
                    color: "#e616181c"
                    border.color: "#14ffffff"
                    opacity: view.popup ? 1 : 0
                    visible: opacity > 0
                    enabled: !!view.popup
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutCubic
                        }
                    }
                    Keys.onEscapePressed: view.back()
                    MouseArea {
                        anchors.fill: parent
                    }
                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 16
                        clip: true
                        contentHeight: body.implicitHeight
                        Column {
                            id: body
                            width: parent.width
                            spacing: 4
                            Label {
                                width: parent.width
                                text: view.pending >= 0 ? view.actions[view.pending].name + "?" : view.popup
                                color: Theme.glacier
                                bottomPadding: 8
                            }
                            Repeater {
                                model: dialog.session ? (view.pending >= 0 ? ["Cancel", "Confirm"] : view.actions.map(a => a.name)) : (view.lines.length ? view.lines : ["No active streams"])
                                delegate: Action {
                                    required property int index
                                    required property string modelData
                                    width: body.width
                                    text: modelData.length > 28 ? modelData.slice(0, 26) + "…" : modelData
                                    font.family: Theme.family
                                    font.pixelSize: 15
                                    enabled: dialog.session
                                    onClicked: {
                                        if (view.pending >= 0) {
                                            if (index === 0)
                                                view.back();
                                            else
                                                root.run(view.actions[view.pending].cmd);
                                        } else if (index === 0)
                                            root.run(view.actions[0].cmd);
                                        else
                                            view.pending = index;
                                    }
                                }
                            }
                        }
                    }
                }

                TrayMenu {
                    id: trayMenu
                    anchors.fill: parent
                    onDismissed: launcher.forceInput()
                }
            }
        }
    }
}
