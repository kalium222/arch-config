pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // track link groups even while the command center is closed
    readonly property var links: Pipewire.linkGroups.values
    readonly property var activeLinks: links.filter(link => link.state === PwLinkState.Active)
    PwObjectTracker {
        objects: {
            const objects = new Set(root.links);
            for (const link of root.links) {
                objects.add(link.source);
                objects.add(link.target);
            }
            return Array.from(objects).filter(object => object != null);
        }
    }

    // application endpoint for each active link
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

    // group capture streams by application, ignoring media titles
    function captureApps(kind) {
        const apps = new Map();
        for (const link of activeLinks) {
            const node = activityNode(kind, link);
            if (!node)
                continue;
            const props = node.properties;
            const name = props["application.name"] || props["application.process.binary"] || node.name;
            const key = props["application.id"] || name || props["client.id"] || node.id;
            apps.set(key, name || node.description || "Unknown application");
        }
        return apps;
    }
    readonly property var microphone: captureApps("Microphone")
    readonly property var video: captureApps("Video")
    property var previousMicrophone: null
    property var previousVideo: null

    function changes(kind, previous, current) {
        const messages = [];
        for (const [key, name] of previous) {
            if (!current.has(key))
                messages.push(name + " stopped using " + kind);
        }
        for (const [key, name] of current) {
            if (!previous.has(key))
                messages.push(name + " started using " + kind);
        }
        return messages;
    }

    // establish a silent baseline, then coalesce PipeWire link changes
    onMicrophoneChanged: settle.restart()
    onVideoChanged: settle.restart()
    Timer {
        id: settle
        running: true
        interval: root.previousMicrophone ? 300 : 1000
        onTriggered: {
            if (root.previousMicrophone) {
                const messages = root.changes("microphone", root.previousMicrophone, root.microphone)
                    .concat(root.changes("video", root.previousVideo, root.video));
                if (messages.length)
                    Notifications.activity(messages.join("\n"));
            }
            root.previousMicrophone = root.microphone;
            root.previousVideo = root.video;
        }
    }
}
