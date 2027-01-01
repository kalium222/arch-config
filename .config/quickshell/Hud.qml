pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray

Item {
    id: hud
    required property Metrics metrics
    required property var panel
    required property bool opened
    required property bool searching

    signal run(var command)
    signal showList(string heading, real anchorX, real anchorY)
    signal session
    signal notifications

    // animation parameter used for surrounding ui elements
    property real reveal: opened ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }
    // turn transparent when searching in desktop entries list
    opacity: searching ? 0.25 : 1
    Behavior on opacity {
        NumberAnimation {
            duration: hud.searching ? 160 : 180
            easing.type: Easing.OutCubic
        }
    }

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null

    readonly property var battery: UPower.displayDevice

    // for audio and activities
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var links: opened || reveal > 0 ? Pipewire.linkGroups.values : []
    readonly property var activeLinks: links.filter(link => link.state === PwLinkState.Active)
    PwObjectTracker {
        objects: {
            const objects = new Set(hud.links);
            for (const link of hud.links) {
                objects.add(link.source);
                objects.add(link.target);
            }
            objects.add(hud.sink);
            return Array.from(objects).filter(object => object != null);
        }
    }

    // Return the application endpoint, not the device or portal supplying it.
    function activityNode(kind, link) {
        const source = link.source;
        const target = link.target;
        if (!source || !target)
            return null;
        const sourceClass = source.properties?.["media.class"];
        const targetClass = target.properties?.["media.class"];
        switch (kind) {
        case "Playback":
            return sourceClass === "Stream/Output/Audio" ? source : null;
        case "Microphone":
            return sourceClass === "Audio/Source"
                && targetClass === "Stream/Input/Audio" ? target : null;
        case "Video":
            return sourceClass === "Video/Source"
                && targetClass === "Stream/Input/Video" ? target : null;
        default:
            return null;
        }
    }
    // get the active sources of `kind`
    // kind: "Playback" | "Microphone" | "Video"
    function sources(kind) {
        const names = new Set();
        for (const link of activeLinks) {
            const node = activityNode(kind, link);
            if (node) {
                const fields = [
                    node.properties?.["application.name"],
                    node.properties?.["media.name"],
                    node.description,
                    node.name,
                ].filter(Boolean);

                const name = [...new Set(fields)].join(" · ");
                names.add(name || "Unknown application");
            }
        }
        return Array.from(names);
    }

    property real brightness: -1
    Process {
        id: light
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const pct = parseInt(text.split(",")[3]);
                hud.brightness = isNaN(pct) ? -1 : pct / 100;
            }
        }
    }
    Timer {
        interval: 3000
        repeat: true
        running: hud.opened
        triggeredOnStart: true
        onTriggered: light.running = true
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    Item {
        id: left
        x: hud.width * 0.19 - width / 2 - 12 * (1 - hud.reveal)
        height: hud.height
        width: hud.metrics.columnWidth
        Column {
            y: left.height * 0.31 - height / 2
            Label {
                font.pixelSize: hud.metrics.clockFont
                opacity: 0.85
                text: Qt.formatTime(clock.date, "HH:mm")
            }
            Label {
                opacity: 0.8
                font.pixelSize: hud.metrics.bodyFont
                width: left.width
                text: Qt.formatDate(clock.date, "dddd, MMM d")
            }
        }
        ListView {
            id: workspaces
            readonly property int slotHeight: hud.metrics.dot * 3 + 6
            width: 32
            height: Math.min(count * slotHeight, left.height * 0.22)
            y: left.height * 0.52 - height / 2
            orientation: ListView.Vertical
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: workspaceList.findIndex(w => w.active)
            function revealCurrent() {
                if (currentIndex >= 0)
                    positionViewAtIndex(currentIndex, ListView.Contain);
            }
            onCurrentIndexChanged: Qt.callLater(revealCurrent)
            onHeightChanged: Qt.callLater(revealCurrent)
            onWorkspaceListChanged: Qt.callLater(revealCurrent)
            readonly property var workspaceList: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor === Hyprland.monitorFor(hud.panel.screen)).sort((a, b) => a.id - b.id)
            model: ScriptModel {
                values: workspaces.workspaceList
            }
            delegate: Item {
                id: workspace
                required property var modelData
                height: workspaces.slotHeight
                width: workspaces.width
                Rectangle {
                    id: dot
                    anchors.centerIn: parent
                    width: hud.metrics.dot
                    height: workspace.modelData.active ? 3 * width : width
                    radius: width / 2
                    color: workspace.modelData.urgent ? "#eda693" : workspace.modelData.active ? Theme.glacier : Theme.ink
                    opacity: workspace.modelData.active || over.hovered ? 1 : workspace.modelData.toplevels.values.length ? 0.65 : 0.24
                    Behavior on height {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                HoverHandler {
                    id: over
                }
                TapHandler {
                    onTapped: workspace.modelData.activate()
                }
            }
        }
        Column {
            visible: !!hud.player
            y: left.height * 0.71 - 12
            Row {
                spacing: 12
                Image {
                    source: hud.player?.trackArtUrl ?? ""
                    visible: status === Image.Ready
                    asynchronous: true
                    sourceSize: Qt.size(width * hud.metrics.factor, height * hud.metrics.factor)
                    width: hud.metrics.cover
                    height: width
                    opacity: 0.8
                    fillMode: Image.PreserveAspectCrop
                }
                Column {
                    spacing: 4
                    Label {
                        width: 180
                        font.pixelSize: hud.metrics.bodyFont
                        text: hud.player?.trackTitle || hud.player?.identity || ""
                    }
                    Label {
                        width: 180
                        text: hud.player?.trackArtist || ""
                        opacity: 0.65
                        font.pixelSize: 16
                    }
                }
            }
            Row {
                Action {
                    iconSize: hud.metrics.statusIcon
                    icon: Icons.skipBack
                    onClicked: hud.player?.previous()
                }
                Action {
                    iconSize: hud.metrics.statusIcon
                    icon: hud.player?.isPlaying ? Icons.pause : Icons.play
                    onClicked: hud.player?.togglePlaying()
                }
                Action {
                    iconSize: hud.metrics.statusIcon
                    icon: Icons.skipForward
                    onClicked: hud.player?.next()
                }
            }
        }
    }

    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.connected && d.type === DeviceType.Wifi)
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int connectedCount: adapter?.devices.values.filter(d => d.connected).length ?? 0

    component Connection: Rectangle {
        required property string symbol
        required property string title
        required property bool active
        signal clicked
        width: right.width
        height: 40
        radius: 12
        color: overLink.hovered ? "#0fffffff" : "transparent"
        Icon {
            id: linkIcon
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            icon: parent.symbol
            size: hud.metrics.statusIcon
            color: parent.active ? Theme.glacier : Theme.ink
            opacity: parent.active ? 1 : 0.6
        }
        Label {
            anchors.left: linkIcon.right
            anchors.leftMargin: hud.metrics.gap
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: parent.title
            font.pixelSize: hud.metrics.bodyFont
            opacity: parent.active ? 0.95 : 0.68
        }
        HoverHandler {
            id: overLink
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: parent.clicked()
        }
    }

    Column {
        id: right
        x: hud.width * 0.81 - width / 2 + 12 * (1 - hud.reveal)
        anchors.verticalCenter: parent.verticalCenter
        width: hud.metrics.columnWidth
        spacing: hud.metrics.groupGap
        Row {
            spacing: hud.metrics.gap
            Gauge {
                metrics: hud.metrics
                visible: !!hud.sink?.audio
                icon: hud.sink?.audio?.muted ? Icons.volumeX : Icons.volume2
                fraction: hud.sink?.audio?.volume ?? 0
                interactive: true
                onClicked: hud.run(["pavucontrol"])
            }
            Gauge {
                metrics: hud.metrics
                visible: hud.brightness >= 0
                icon: Icons.sun
                fraction: Math.max(0, hud.brightness)
            }
            Gauge {
                metrics: hud.metrics
                visible: hud.battery?.isPresent ?? false
                icon: Icons.battery
                fraction: hud.battery?.percentage ?? 0
            }
        }
        Column {
            spacing: 8
            Connection {
                symbol: Icons.wifi
                active: hud.devices.some(d => d.connected)
                title: hud.wifi ? (hud.wifi.networks.values.find(n => n.connected)?.name || "Wi-Fi") : (active ? "Wired" : "Offline")
                onClicked: hud.run(["ghostty", "-e", "nmtui"])
            }
            Connection {
                symbol: Icons.bluetooth
                active: hud.adapter?.enabled ?? false
                title: active ? hud.connectedCount + " connected" : "Bluetooth off"
                onClicked: hud.run(["ghostty", "-e", "bluetui"])
            }
        }
        Row {
            id: activity
            spacing: 12
            Repeater {
                model: ["Playback", "Microphone", "Video"]
                delegate: Action {
                    required property int index
                    required property string modelData
                    readonly property var names: hud.sources(modelData)
                    visible: names.length > 0
                    iconSize: hud.metrics.statusIcon
                    icon: [Icons.play, Icons.mic, Icons.screenShare][index]
                    ink: index ? Theme.glacier : Theme.ink
                    onClicked: hud.showList(modelData, right.x + x + width / 2, right.y + activity.y)
                }
            }
        }
        Flickable {
            width: right.width
            height: Math.min(tray.height, 120)
            contentHeight: tray.height
            clip: true
            Grid {
                id: tray
                columns: 6
                Repeater {
                    model: SystemTray.items
                    delegate: Item {
                        id: slot
                        required property var modelData
                        width: 40
                        height: 40
                        Image {
                            anchors.centerIn: parent
                            source: slot.modelData.icon
                            width: hud.metrics.trayIcon
                            height: width
                            sourceSize: Qt.size(width * hud.metrics.factor, height * hud.metrics.factor)
                            fillMode: Image.PreserveAspectFit
                            layer.enabled: !mouse.containsMouse && GraphicsInfo.api !== GraphicsInfo.Software
                            layer.effect: MultiEffect {
                                saturation: -1
                                brightness: 0.45
                                contrast: -0.35
                            }
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: event => {
                                const item = slot.modelData;
                                if (event.button === Qt.MiddleButton)
                                    item.secondaryActivate();
                                else if (event.button === Qt.RightButton || item.onlyMenu) {
                                    const pos = slot.mapToItem(null, 0, 0);
                                    if (item.hasMenu)
                                        item.display(hud.panel, pos.x, pos.y);
                                } else
                                    item.activate();
                            }
                            onWheel: event => slot.modelData.scroll(event.angleDelta.y || event.angleDelta.x, !event.angleDelta.y)
                        }
                    }
                }
            }
        }
    }
    Action {
        iconSize: hud.metrics.statusIcon
        x: hud.width * 0.94 - 20
        y: hud.height * 0.08 - 20
        icon: Icons.bell
        onClicked: hud.notifications()
    }
    Action {
        iconSize: hud.metrics.statusIcon
        x: hud.width * 0.94 - 20
        y: hud.height * 0.92 - 20
        icon: Icons.power
        opacity: 0.65
        onClicked: hud.session()
    }
}
