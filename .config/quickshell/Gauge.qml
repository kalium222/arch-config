import QtQuick

Action {
    id: ring
    required property real fraction
    width: 48
    height: 48
    radius: 24
    font.pixelSize: 18
    onFractionChanged: canvas.requestPaint()
    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.lineWidth = 2;
            ctx.lineCap = "round";
            ctx.strokeStyle = "#41454c";
            ctx.beginPath();
            ctx.arc(24, 24, 22, 0, 2 * Math.PI);
            ctx.stroke();
            const start = -Math.PI / 2;
            ctx.strokeStyle = Theme.glacier;
            ctx.beginPath();
            ctx.arc(24, 24, 22, start, start + 2 * Math.PI * Math.max(0, Math.min(1, ring.fraction)));
            ctx.stroke();
        }
    }
}
