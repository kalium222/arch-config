pragma ComponentBehavior: Bound
import QtQuick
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
    required property var panel
    required property bool opened
    required property bool searching
    signal run(var command)
    signal showList(string heading, var items, real anchorX, real anchorY)
    signal session
    signal notifications
    property real reveal: opened ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }
    opacity: searching ? 0.25 : 1
    Behavior on opacity {
        NumberAnimation {
            duration: hud.searching ? 160 : 180
            easing.type: Easing.OutCubic
        }
    }

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice
    readonly property var streams: opened ? Pipewire.nodes.values.filter(n => n.isStream || n.name.includes("xdg-desktop-portal")) : []
    PwObjectTracker {
        objects: hud.sink ? [hud.sink, ...hud.streams] : hud.streams
    }
    function sources(kind) {
        return streams.filter(n => {
            const cls = n.properties?.["media.class"];
            if (kind === "Screen")
                return cls === "Video/Source" && n.name.includes("xdg-desktop-portal");
            return cls === (kind === "Microphone" ? "Stream/Input/Audio" : "Stream/Output/Audio");
        }).map(n => n.properties?.["application.name"] || n.description || n.name);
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
        x: hud.width * 0.19 - 96 - 12 * (1 - hud.reveal)
        height: hud.height
        width: 220
        Column {
            y: left.height * 0.27 - 32
            Label {
                font.pixelSize: 56
                opacity: 0.85
                text: Qt.formatTime(clock.date, "HH:mm")
            }
            Label {
                opacity: 0.65
                text: Qt.formatDate(clock.date, "dddd, MMM d")
            }
        }
        ListView {
            id: workspaces
            readonly property int slotHeight: 28
            width: 32
            height: Math.min(count * slotHeight, left.height * 0.26)
            y: left.height * 0.55 - height / 2
            orientation: ListView.Vertical
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: model.findIndex(w => w.active)
            function revealCurrent() {
                if (currentIndex >= 0)
                    positionViewAtIndex(currentIndex, ListView.Contain)
            }
            onCurrentIndexChanged: Qt.callLater(revealCurrent)
            onHeightChanged: Qt.callLater(revealCurrent)
            onModelChanged: Qt.callLater(revealCurrent)
            model: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor === Hyprland.monitorFor(hud.panel.screen)).sort((a, b) => a.id - b.id)
            delegate: Item {
                id: workspace
                required property var modelData
                height: workspaces.slotHeight
                width: workspaces.width
                Rectangle {
                    id: dot
                    anchors.centerIn: parent
                    width: 8
                    height: workspace.modelData.active ? 24 : 8
                    radius: 4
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
            y: left.height * 0.74 - 24
            Row {
                spacing: 12
                Image {
                    source: hud.player?.trackArtUrl ?? ""
                    visible: status === Image.Ready
                    asynchronous: true
                    sourceSize: Qt.size(48, 48)
                    width: 48
                    height: 48
                    opacity: 0.8
                    fillMode: Image.PreserveAspectCrop
                }
                Column {
                    spacing: 4
                    Label {
                        width: 180
                        text: hud.player?.trackTitle || hud.player?.identity || ""
                    }
                    Label {
                        width: 180
                        text: hud.player?.trackArtist || ""
                        opacity: 0.65
                        font.pixelSize: 14
                    }
                }
            }
            Row {
                Action {
                    icon: Icons.skipBack
                    onClicked: hud.player?.previous()
                }
                Action {
                    icon: hud.player?.isPlaying ? Icons.pause : Icons.play
                    onClicked: hud.player?.togglePlaying()
                }
                Action {
                    icon: Icons.skipForward
                    onClicked: hud.player?.next()
                }
            }
        }
    }

    Item {
        id: right
        x: hud.width * 0.81 - 96 + 12 * (1 - hud.reveal)
        width: 192
        height: hud.height
        Row {
            y: right.height * 0.27 - 24
            spacing: 18
            opacity: 0.8
            Gauge {
                visible: !!hud.sink?.audio
                icon: hud.sink?.audio?.muted ? Icons.volumeX : Icons.volume2
                fraction: hud.sink?.audio?.volume ?? 0
                onClicked: hud.run(["pavucontrol"])
            }
            Gauge {
                visible: hud.brightness >= 0
                icon: Icons.sun
                fraction: hud.brightness
            }
            Gauge {
                visible: hud.battery?.isPresent ?? false
                icon: Icons.battery
                fraction: hud.battery?.percentage ?? 0
            }
        }
        Row {
            y: right.height * 0.40 - 20
            Action {
                icon: Icons.wifi
                opacity: Networking.devices.values.some(d => d.connected) ? 0.85 : 0.35
                onClicked: hud.run(["ghostty", "-e", "nmtui"])
            }
            Action {
                icon: Icons.bluetooth
                opacity: Bluetooth.defaultAdapter?.enabled ? 0.85 : 0.35
                onClicked: hud.run(["ghostty", "-e", "bluetui"])
            }
        }
        Row {
            y: right.height * 0.57 - 20
            Repeater {
                model: ["Playback", "Microphone", "Screen"]
                delegate: Action {
                    required property int index
                    required property string modelData
                    readonly property var names: hud.sources(modelData)
                    visible: names.length > 0
                    icon: [Icons.play, Icons.mic, Icons.screenShare][index]
                    ink: index ? Theme.glacier : Theme.ink
                    onClicked: hud.showList(modelData, names, right.x, right.height * 0.57)
                }
            }
        }
        Flickable {
            y: right.height * 0.67 - 16
            width: 216
            height: 96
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
                        width: 36
                        height: 32
                        Image {
                            anchors.centerIn: parent
                            source: slot.modelData.icon
                            sourceSize: Qt.size(20, 20)
                            opacity: mouse.containsMouse ? 1 : 0.65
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
        x: hud.width * 0.94 - 20
        y: hud.height * 0.08 - 20
        icon: Icons.bell
        onClicked: hud.notifications()
    }
    Action {
        x: hud.width * 0.94 - 20
        y: hud.height * 0.92 - 20
        icon: Icons.power
        opacity: 0.65
        onClicked: hud.session()
    }
}
