import QtQuick

Item {
    id: root
    required property int page
    property int tool: 0
    property real pointScale: 1
    property var currentPoints: []
    property var eraseIds: []
    signal textRequested(int page, real x, real y)

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const marks = annotations.annotations
            ctx.strokeStyle = "#e53935"
            ctx.fillStyle = "#e53935"
            ctx.lineWidth = 2 * root.pointScale
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            for (let i = 0; i < marks.length; ++i) {
                const mark = marks[i]
                if (mark.page !== root.page)
                    continue
                if (mark.erasable && root.eraseIds.indexOf(mark.id) !== -1)
                    continue
                ctx.globalAlpha = mark.opacity === undefined ? 1 : mark.opacity
                ctx.strokeStyle = mark.color || "#e53935"
                ctx.fillStyle = mark.color || "#e53935"
                ctx.lineWidth = (mark.penWidth || 2) * root.pointScale
                if (mark.type === "ink")
                    drawPath(ctx, mark.points)
                else if (mark.type === "text") {
                    const boxWidth = mark.boxWidth || 0.3
                    const boxHeight = mark.boxHeight || 0.1
                    const x = Math.min(mark.x, 1 - boxWidth) * width
                    const y = Math.min(mark.y, 1 - boxHeight) * height
                    ctx.save()
                    ctx.beginPath()
                    ctx.rect(x, y, boxWidth * width, boxHeight * height)
                    ctx.clip()
                    const family = String(mark.fontFamily || "sans-serif").replace(/["\\]/g, "")
                    ctx.font = Math.max(1, (mark.fontSize || 12) * root.pointScale) + "px \"" + family + "\""
                    ctx.textBaseline = "top"
                    ctx.fillText(mark.text, x + 2 * root.pointScale, y + 2 * root.pointScale,
                                 Math.max(1, boxWidth * width - 4 * root.pointScale))
                    ctx.restore()
                }
            }
            ctx.globalAlpha = annotations.drawingTool === 1 ? 0.35 : 1
            ctx.strokeStyle = annotations.drawingColor
            ctx.lineWidth = annotations.drawingWidth * root.pointScale
            drawPath(ctx, root.currentPoints)
        }
        function drawPath(ctx, points) {
            if (!points || points.length < 2)
                return
            ctx.beginPath()
            ctx.moveTo(points[0].x * width, points[0].y * height)
            for (let j = 1; j < points.length; ++j)
                ctx.lineTo(points[j].x * width, points[j].y * height)
            ctx.stroke()
        }
    }
    Connections {
        target: annotations
        function onChanged() { canvas.requestPaint() }
        function onOptionsChanged() { canvas.requestPaint() }
    }
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onPointScaleChanged: canvas.requestPaint()
    onPageChanged: canvas.requestPaint()

    MouseArea {
        anchors.fill: parent
        enabled: root.tool !== 0
        cursorShape: root.tool === 1 ? Qt.CrossCursor : Qt.IBeamCursor
        preventStealing: true
        function point(mouse) {
            return { x: Math.max(0, Math.min(1, mouse.x / width)),
                     y: Math.max(0, Math.min(1, mouse.y / height)) }
        }
        function collectErasures(mouse) {
            const marks = annotations.annotations
            const found = root.eraseIds.slice()
            for (let i = marks.length - 1; i >= 0; --i) {
                const mark = marks[i]
                if (mark.page !== root.page || mark.type !== "ink" || !mark.erasable
                        || found.indexOf(mark.id) !== -1)
                    continue
                const points = mark.points
                const radius = Math.max(8, (mark.penWidth || 2) * root.pointScale / 2 + 5)
                for (let j = 1; j < points.length; ++j) {
                    const ax = points[j - 1].x * width, ay = points[j - 1].y * height
                    const bx = points[j].x * width, by = points[j].y * height
                    const dx = bx - ax, dy = by - ay
                    const lengthSquared = dx * dx + dy * dy
                    const t = lengthSquared ? Math.max(0, Math.min(1,
                                  ((mouse.x - ax) * dx + (mouse.y - ay) * dy) / lengthSquared)) : 0
                    const distanceX = mouse.x - (ax + t * dx)
                    const distanceY = mouse.y - (ay + t * dy)
                    if (distanceX * distanceX + distanceY * distanceY <= radius * radius) {
                        found.push(mark.id)
                        break
                    }
                }
            }
            root.eraseIds = found
            canvas.requestPaint()
        }
        onPressed: function(mouse) {
            if (root.tool === 1) {
                if (annotations.drawingTool === 2) {
                    root.eraseIds = []
                    collectErasures(mouse)
                } else {
                    root.currentPoints = [point(mouse)]
                }
                canvas.requestPaint()
            }
        }
        onPositionChanged: function(mouse) {
            if (pressed && root.tool === 1) {
                if (annotations.drawingTool === 2)
                    collectErasures(mouse)
                else
                    root.currentPoints.push(point(mouse))
                canvas.requestPaint()
            }
        }
        onReleased: function(mouse) {
            if (root.tool === 1) {
                if (annotations.drawingTool === 2) {
                    collectErasures(mouse)
                    annotations.eraseInks(root.eraseIds)
                    root.eraseIds = []
                } else {
                    root.currentPoints.push(point(mouse))
                    annotations.addInk(root.page, root.currentPoints)
                }
                root.currentPoints = []
                canvas.requestPaint()
            } else if (root.tool === 2) {
                const p = point(mouse)
                root.textRequested(root.page, p.x, p.y)
            }
        }
        onCanceled: { root.currentPoints = []; root.eraseIds = []; canvas.requestPaint() }
    }
}
