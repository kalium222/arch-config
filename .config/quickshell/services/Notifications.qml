pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    // keep the displayed text during fade-out
    property var current: null
    property bool opened: false
    property string application: ""
    property string icon: ""
    property string summary: ""
    property string body: ""
    property string time: ""
    property int urgency: NotificationUrgency.Normal
    signal presented()

    NotificationServer {
        keepOnReload: false
        onNotification: notification => {
            notification.tracked = true;
            root.close(true);
            root.current = notification;
            root.refresh();
        }
    }

    // a replacement may update the same notification in place
    Connections {
        target: root.current
        function onSummaryChanged() { root.refresh(); }
        function onBodyChanged() { root.refresh(); }
        function onAppIconChanged() { root.refresh(); }
        function onAppNameChanged() { root.refresh(); }
        function onUrgencyChanged() { root.refresh(); }
        function onClosed() {
            root.current = null;
            root.opened = false;
            timeout.stop();
        }
    }
    function refresh() {
        if (current)
            present(current.appName, current.appIcon, current.summary, current.body, current.urgency);
    }
    function activity(message) {
        close(true);
        present("Activity", "", "Capture activity", message, NotificationUrgency.Normal);
    }
    function present(name, appIcon, title, text, priority) {
        application = name || "Notification";
        icon = appIcon;
        summary = title;
        body = text;
        urgency = priority;
        time = Qt.formatTime(new Date(), "HH:mm");
        presented();
        opened = true;
        remaining = priority === NotificationUrgency.Low ? 3000
                  : priority === NotificationUrgency.Critical ? 10000 : 5000;
        resume();
    }
    function close(expired) {
        timeout.stop();
        opened = false;
        const previous = current;
        current = null;
        if (previous) {
            if (expired)
                previous.expire();
            else
                previous.dismiss();
        }
    }

    // preserve the remaining time across hover changes
    property bool hovered: false
    property int remaining: 0
    property double deadline: 0
    onHoveredChanged: {
        if (hovered && timeout.running) {
            remaining = Math.max(1, deadline - Date.now());
            timeout.stop();
        } else if (!hovered) {
            resume();
        }
    }
    function resume() {
        if (!opened || hovered)
            return;
        deadline = Date.now() + remaining;
        timeout.interval = remaining;
        timeout.restart();
    }
    Timer {
        id: timeout
        onTriggered: root.close(true)
    }
}
