import QtQuick
import qs.theme

Column {
    id: ring
    required property Metrics metrics
    required property real fraction
    required property string icon
    property bool interactive: false
    signal clicked
    spacing: 8
    Action {
        width: ring.metrics.gauge
        height: width
        radius: width / 2
        icon: ring.icon
        iconSize: ring.metrics.statusIcon
        enabled: ring.interactive
        onClicked: ring.clicked()
        Canvas {
            id: canvas
            anchors.centerIn: parent
            width: 2 * parent.width
            height: width
            scale: 0.5
            property real progress: Math.max(0, Math.min(1, ring.fraction))
            onProgressChanged: requestPaint()
            onCanvasSizeChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const mid = canvasSize.width / 2;
                ctx.lineWidth = 3 / scale;
                ctx.lineCap = "round";
                const radius = mid - ctx.lineWidth;
                ctx.strokeStyle = "#42ffffff";
                ctx.beginPath();
                ctx.arc(mid, mid, radius, 0, 2 * Math.PI);
                ctx.stroke();
                if (progress <= 0)
                    return;
                const start = -Math.PI / 2;
                ctx.strokeStyle = Theme.glacier;
                ctx.beginPath();
                ctx.arc(mid, mid, radius, start, start + 2 * Math.PI * progress);
                ctx.stroke();
            }
        }
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Math.round(ring.fraction * 100) + "%"
        opacity: 0.88
    }
}
