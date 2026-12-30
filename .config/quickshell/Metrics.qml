import QtQuick

// One instance per overlay. Dimensions are already logical pixels.
// Scale the whole scene once so hit targets and popovers follow the same transform.
QtObject {
    required property real screenWidth
    required property real screenHeight
    readonly property real userScale: Theme.userScale
    readonly property real layoutWidth: Math.min(screenWidth, screenHeight * 16 / 9)
    readonly property real layoutHeight: Math.min(screenHeight, layoutWidth * 3 / 4)
    readonly property real baseScale: Math.max(0.75, Math.min(1.5, screenWidth / 1920, screenHeight / 1080))
    // Keep room for both side columns even on small displays or at high userScale.
    readonly property real factor: Math.max(0.01, Math.min(baseScale * userScale, layoutWidth / 1480, layoutHeight / 800))

    readonly property int launcherWidth: 600
    readonly property int inputHeight: 64
    readonly property int rowHeight: 52
    readonly property int appIcon: 32
    readonly property int inputFont: 24
    readonly property int bodyFont: 18
    readonly property int clockFont: 64
    readonly property int dot: 10
    readonly property int cover: 64
    readonly property int gauge: 64
    readonly property int statusIcon: 26
    readonly property int trayIcon: 24
    readonly property int groupGap: 36
    readonly property int gap: 16
    readonly property int columnWidth: 256
}
