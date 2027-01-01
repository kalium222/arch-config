import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.components
import qs.services
import qs.theme

PanelWindow {
    id: toast
    anchors.bottom: true
    margins.bottom: Math.round(metrics.screenHeight * 0.08)
    implicitWidth: Math.ceil(card.width * metrics.factor)
    implicitHeight: Math.ceil(card.height * metrics.factor) + 10
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-notification"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: card.opacity > 0
    mask: Region { item: card }

    // choose the focused output when the notification arrives
    Connections {
        target: Notifications
        function onPresented() {
            const monitor = Hyprland.focusedMonitor;
            const output = Quickshell.screens.find(s => s.name === monitor?.name);
            if (output)
                toast.screen = output;
        }
    }
    Metrics {
        id: metrics
        screenWidth: toast.screen?.width ?? 1920
        screenHeight: toast.screen?.height ?? 1080
    }

    Rectangle {
        id: card
        width: 420
        height: content.height + 32
        scale: metrics.factor
        transformOrigin: Item.TopLeft
        y: 10 * (1 - opacity)
        radius: 16
        color: "#f216181c"
        border.color: "#24ffffff"
        opacity: Notifications.opened ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Notifications.opened ? Theme.enter : Theme.leave
                easing.type: Easing.OutCubic
            }
        }
        readonly property color accent: Notifications.urgency === NotificationUrgency.Critical ? "#eda693"
                                      : Notifications.urgency === NotificationUrgency.Low ? Theme.ink : Theme.glacier

        // application icon
        Image {
            id: appIcon
            x: 16
            y: 16
            width: 36
            height: width
            fillMode: Image.PreserveAspectFit
            source: {
                const icon = Notifications.icon;
                if (!icon)
                    return "";
                if (icon.startsWith("/"))
                    return "file://" + icon;
                if (icon.startsWith("file:") || icon.startsWith("image://"))
                    return icon;
                return Quickshell.iconPath(icon);
            }
        }
        Icon {
            anchors.centerIn: appIcon
            visible: appIcon.status !== Image.Ready
            icon: Icons.bell
            color: card.accent
        }

        // notification content
        Column {
            id: content
            x: 66
            y: 16
            width: parent.width - x - 18
            spacing: 5
            Item {
                width: parent.width
                height: timestamp.implicitHeight
                Label {
                    width: parent.width - timestamp.width - 12
                    text: Notifications.application
                    color: card.accent
                    font.pixelSize: 14
                }
                Label {
                    id: timestamp
                    anchors.right: parent.right
                    text: Notifications.time
                    font.pixelSize: 14
                    opacity: 0.6
                }
            }
            Label {
                width: parent.width
                text: Notifications.summary
                visible: !!text
                font.pixelSize: 18
                maximumLineCount: 2
                wrapMode: Text.Wrap
            }
            Label {
                width: parent.width
                text: Notifications.body
                visible: !!text
                opacity: 0.8
                maximumLineCount: 5
                wrapMode: Text.Wrap
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            enabled: Notifications.opened
            onContainsMouseChanged: Notifications.hovered = containsMouse
            onClicked: Notifications.close(false)
        }
    }
}
