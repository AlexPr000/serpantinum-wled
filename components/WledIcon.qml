import QtQuick

Item {
    id: root

    property real size: 16
    property color color: "#c7d97e"
    property bool on: true

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    // Clean, unmistakable lightbulb icon rendered with crisp anti-aliased Canvas
    Canvas {
        id: canvas
        anchors.fill: parent
        renderTarget: Canvas.Image
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.reset();

            const c = root.color;
            ctx.fillStyle = c;
            ctx.strokeStyle = c;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            const cx = w * 0.5;
            const sw = Math.max(1.2, w * 0.095);

            // Bulb dome (clean classic silhouette)
            const br = w * (root.on ? 0.28 : 0.29);
            const cy = h * 0.40;

            ctx.beginPath();
            ctx.arc(cx, cy, br, Math.PI * 0.78, Math.PI * 2.22, false);
            ctx.lineTo(cx + br * 0.52, h * 0.70);
            ctx.quadraticCurveTo(cx + br * 0.48, h * 0.74, cx + br * 0.30, h * 0.74);
            ctx.lineTo(cx - br * 0.30, h * 0.74);
            ctx.quadraticCurveTo(cx - br * 0.48, h * 0.74, cx - br * 0.52, h * 0.70);
            ctx.closePath();

            if (root.on) {
                ctx.fill();
            } else {
                ctx.lineWidth = sw;
                ctx.stroke();
            }

            // Screw base bars
            ctx.lineWidth = Math.max(1.2, w * 0.09);
            ctx.beginPath();
            ctx.moveTo(cx - w * 0.13, h * 0.84);
            ctx.lineTo(cx + w * 0.13, h * 0.84);
            ctx.stroke();

            ctx.beginPath();
            ctx.moveTo(cx - w * 0.08, h * 0.94);
            ctx.lineTo(cx + w * 0.08, h * 0.94);
            ctx.stroke();

            // Subtle rays when ON
            if (root.on) {
                ctx.lineWidth = Math.max(1.1, w * 0.08);
                const rays = [
                    [cx, h * 0.05, cx, h * 0.11],
                    [w * 0.13, h * 0.17, w * 0.19, h * 0.22],
                    [w * 0.87, h * 0.17, w * 0.81, h * 0.22],
                    [w * 0.06, cy, w * 0.13, cy],
                    [w * 0.94, cy, w * 0.87, cy]
                ];
                for (let i = 0; i < rays.length; i++) {
                    const r = rays[i];
                    ctx.beginPath();
                    ctx.moveTo(r[0], r[1]);
                    ctx.lineTo(r[2], r[3]);
                    ctx.stroke();
                }
            } else {
                // Crisp diagonal slash when OFF
                ctx.lineWidth = Math.max(1.4, w * 0.105);
                ctx.beginPath();
                ctx.moveTo(w * 0.16, h * 0.82);
                ctx.lineTo(w * 0.84, h * 0.14);
                ctx.stroke();
            }
        }
    }

    onColorChanged: canvas.requestPaint()
    onOnChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
}
