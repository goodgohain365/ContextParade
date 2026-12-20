import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 03_spring_sakura: 前后车轮顺时针向前滚动（底层旋转辐条 + 前景胎壁滚动高光）

    static func drawSakuraWheelsUnderlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        tiltDeg: CGFloat,
        tailPhase: CGFloat
    ) {
        // 负角 = Cocoa 左下角坐标系下的顺时针旋转（从左向右骑行向前滚动）
        let wheelAngle = -tailPhase * 0.52
        // 精确拟合自 skins/03_spring_sakura/body.png (640x581) 的前后轮圆心
        let wheels: [(CGFloat, CGFloat, CGFloat)] = [
            (0.33497, 0.17212, 0.00), // 后轮
            (0.83607, 0.17195, 0.38), // 前轮（相位微错开更自然）
        ]
        let rSpoke = h * 0.104
        let rHub = h * 0.029
        let spokeOuterW = max(1.55, h * 0.040)
        let spokeInnerW = max(0.82, h * 0.021)
        let darkBrown = NSColor.fromHex("#37150B").cgColor
        let mintFill = NSColor.fromHex("#C5F3D7").cgColor

        ctx.saveGState()
        ctx.translateBy(x: x + w * 0.5, y: y + h * 0.5)
        ctx.rotate(by: tiltDeg * .pi / 180.0)

        for (nx, ny, phaseOff) in wheels {
            let wx = (nx - 0.5) * w
            let wy = (ny - 0.5) * h
            let ang0 = wheelAngle + phaseOff

            ctx.saveGState()
            ctx.translateBy(x: wx, y: wy)
            ctx.rotate(by: ang0)

            // 5 根均匀辐条（周期 72°，远高于 30fps 每帧转角，杜绝车轮倒转伪影）
            let spokeCount = 5
            ctx.setLineCap(.round)
            // 先画深棕描边层
            ctx.setStrokeColor(darkBrown)
            ctx.setLineWidth(spokeOuterW)
            ctx.beginPath()
            for i in 0..<spokeCount {
                let a = CGFloat(i) * (2.0 * .pi / CGFloat(spokeCount))
                ctx.move(to: .zero)
                ctx.addLine(to: CGPoint(x: cos(a) * rSpoke, y: sin(a) * rSpoke))
            }
            ctx.strokePath()

            // 再画薄荷绿辐条内芯
            ctx.setStrokeColor(mintFill)
            ctx.setLineWidth(spokeInnerW)
            ctx.beginPath()
            for i in 0..<spokeCount {
                let a = CGFloat(i) * (2.0 * .pi / CGFloat(spokeCount))
                ctx.move(to: .zero)
                ctx.addLine(to: CGPoint(x: cos(a) * rSpoke, y: sin(a) * rSpoke))
            }
            ctx.strokePath()

            // 第 0 根辐条外端附一颗樱粉色迷你气门花瓣点（打破对称，强化顺时针滚动视觉追踪）
            let beadR = max(0.95, h * 0.024)
            let bx = rSpoke * 0.72
            ctx.setFillColor(NSColor.fromHex("#FF8FB1", alpha: 0.96).cgColor)
            ctx.fillEllipse(in: CGRect(x: bx - beadR, y: -beadR, width: beadR * 2, height: beadR * 2))
            let coreR = beadR * 0.45
            ctx.setFillColor(NSColor.fromHex("#FFF6FA", alpha: 0.95).cgColor)
            ctx.fillEllipse(in: CGRect(x: bx - coreR, y: -coreR, width: coreR * 2, height: coreR * 2))

            // 轮心小轮毂（后轮会被链条护罩自然遮住，前轮在前叉末端露出一圈精致轴心）
            ctx.setFillColor(darkBrown)
            ctx.fillEllipse(in: CGRect(x: -rHub, y: -rHub, width: rHub * 2, height: rHub * 2))
            let innerHub = rHub * 0.58
            ctx.setFillColor(mintFill)
            ctx.fillEllipse(in: CGRect(x: -innerHub, y: -innerHub, width: innerHub * 2, height: innerHub * 2))

            ctx.restoreGState()
        }

        // 远侧小猫腿 + 远曲柄 + 远脚踏板（相位差 π，位于车身与链条罩后层，略加深毛色体现纵深）
        let pedalAngleCW = tailPhase * 0.52
        drawSakuraPedalAssembly(ctx: ctx, w: w, h: h, angleCW: pedalAngleCW + .pi, isFar: true)

        ctx.restoreGState()
    }

    static func drawSakuraWheelsOverlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        tiltDeg: CGFloat,
        swimEnergy: CGFloat,
        tailPhase: CGFloat,
        phaseTime: CGFloat
    ) {
        let wheelAngle = -tailPhase * 0.52
        let wheels: [(CGFloat, CGFloat, CGFloat)] = [
            (0.33497, 0.17212, 0.00),
            (0.83607, 0.17195, 0.38),
        ]
        let rTire = h * 0.128

        // 1. 轮胎橡胶外圈上同步顺时针转动的柔和胎壁高光短弧（自动避开上方挡泥板遮挡区）
        ctx.saveGState()
        ctx.translateBy(x: x + w * 0.5, y: y + h * 0.5)
        ctx.rotate(by: tiltDeg * .pi / 180.0)

        // 近侧小猫腿 + 白色小爪 + 近曲柄 + 近脚踏板（在无腿 body.png 之上，与车轮顺时针同步踩踏）
        let pedalAngleCW = tailPhase * 0.52
        drawSakuraPedalAssembly(ctx: ctx, w: w, h: h, angleCW: pedalAngleCW, isFar: false)

        ctx.setLineCap(.round)
        ctx.setLineWidth(max(0.85, h * 0.022))

        for (nx, ny, phaseOff) in wheels {
            let wx = (nx - 0.5) * w
            let wy = (ny - 0.5) * h
            for m in 0..<3 {
                let a = wheelAngle + phaseOff + CGFloat(m) * (2.0 * .pi / 3.0)
                // 上方 sin(a) > 0.25 位于挡泥板下方，平滑淡出避免压过薄荷绿挡泥板
                let vis = max(0.0, min(1.0, (0.28 - sin(a)) / 0.42))
                if vis < 0.05 { continue }
                ctx.setStrokeColor(NSColor.fromHex("#E6CBB0", alpha: 0.55 * vis).cgColor)
                ctx.beginPath()
                ctx.addArc(center: CGPoint(x: wx, y: wy), radius: rTire, startAngle: a - 0.18, endAngle: a + 0.18, clockwise: false)
                ctx.strokePath()
            }
        }
        ctx.restoreGState()

        // 2. 车轮触地处两缕贴地向后飞掠的极轻路面微风线（增强骑行前行感）
        let groundXs: [CGFloat] = [0.26, 0.76]
        for (idx, gxNorm) in groundXs.enumerated() {
            let p = (phaseTime * (2.2 + 1.6 * swimEnergy) + CGFloat(idx) * 0.48).truncatingRemainder(dividingBy: 1.0)
            let alpha = sin(p * .pi) * (0.28 + 0.32 * swimEnergy)
            if alpha < 0.04 { continue }
            let gx = x + w * gxNorm - p * (5.5 + 3.5 * swimEnergy)
            let gy = baseY + 1.4 + CGFloat(idx) * 0.6
            let segLen: CGFloat = 3.8 + 2.4 * swimEnergy
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex("#FFE6F0", alpha: alpha).cgColor)
            ctx.setLineWidth(0.95)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: gx, y: gy))
            ctx.addLine(to: CGPoint(x: gx - segLen, y: gy))
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 03_spring_sakura: 360° 踩脚踏板动画（双腿 + 白色小爪 + 曲柄 + 水平脚踏）

    private static func drawSakuraPedalAssembly(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        angleCW: CGFloat,
        isFar: Bool
    ) {
        // 映射到 body.png (640x581) 原始顶左像素系，确保与无腿底图亚像素对齐
        ctx.saveGState()
        ctx.translateBy(x: -w * 0.5, y: h * 0.5)
        ctx.scaleBy(x: w / 640.0, y: -h / 581.0)

        let outlineCol = NSColor.fromHex("#3B150A").cgColor
        let furCol = NSColor.fromHex(isFar ? "#E8C692" : "#FDE8BD").cgColor
        let pawCol = NSColor.fromHex(isFar ? "#EEE2CA" : "#FFF8E6").cgColor
        let crankCol = NSColor.fromHex(isFar ? "#A4B49C" : "#C7D5BD").cgColor
        let pedalCol = NSColor.fromHex(isFar ? "#8A542E" : "#AD7143").cgColor

        let hubX: CGFloat = 347.5 + (isFar ? 14.0 : 0.0)
        let hubY: CGFloat = 474.5 + (isFar ? -4.0 : 0.0)
        let crankR: CGFloat = 33.5 * (isFar ? 0.95 : 1.0)
        let outlineW: CGFloat = 7.4

        let px = hubX + cos(angleCW) * crankR
        let py = hubY + sin(angleCW) * crankR

        // 1. 曲柄臂（牙盘中心 -> 脚踏轴心）
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(outlineCol)
        ctx.setLineWidth(21.0)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: hubX, y: hubY))
        ctx.addLine(to: CGPoint(x: px, y: py))
        ctx.strokePath()

        ctx.setStrokeColor(crankCol)
        ctx.setLineWidth(8.2)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: hubX, y: hubY))
        ctx.addLine(to: CGPoint(x: px, y: py))
        ctx.strokePath()

        if !isFar {
            ctx.setFillColor(outlineCol)
            ctx.fillEllipse(in: CGRect(x: hubX - 9.0, y: hubY - 9.0, width: 18.0, height: 18.0))
            ctx.setFillColor(crankCol)
            ctx.fillEllipse(in: CGRect(x: hubX - 4.2, y: hubY - 4.2, width: 8.4, height: 8.4))
        }

        // 2. 始终保持水平的棕色脚踏板
        let pedalW: CGFloat = isFar ? 48.0 : 52.0
        let pedalH: CGFloat = isFar ? 15.5 : 16.5
        let pedalOW: CGFloat = 6.8
        let outerPedalRect = CGRect(
            x: px - pedalW * 0.5 - pedalOW * 0.5,
            y: py - pedalH * 0.5 - pedalOW * 0.5,
            width: pedalW + pedalOW,
            height: pedalH + pedalOW
        )
        let innerPedalRect = CGRect(
            x: px - pedalW * 0.5 + pedalOW * 0.5,
            y: py - pedalH * 0.5 + pedalOW * 0.5,
            width: pedalW - pedalOW,
            height: pedalH - pedalOW
        )
        ctx.setFillColor(outlineCol)
        ctx.addPath(CGPath(roundedRect: outerPedalRect, cornerWidth: 8.5, cornerHeight: 8.5, transform: nil))
        ctx.fillPath()
        ctx.setFillColor(pedalCol)
        ctx.addPath(CGPath(roundedRect: innerPedalRect, cornerWidth: 4.0, cornerHeight: 4.0, transform: nil))
        ctx.fillPath()

        // 3. 圆润 Q 版小猫腿 + 白色小爪（双通道并集轮廓，无折角、自然融入猫身）
        let pedalTop = py - pedalH * 0.5
        let downT = (sin(angleCW) + 1.0) * 0.5 // 0 = 12点最高，1 = 6点最低
        let fwdT = cos(angleCW)                // +1 = 3点前伸，-1 = 9点后收

        let hipX: CGFloat = (isFar ? 366.0 : 343.0) + fwdT * 2.5
        let hipY: CGFloat = (isFar ? 348.0 : 353.0) + downT * 13.0
        let ankleX: CGFloat = px + 1.5
        let ankleY: CGFloat = pedalTop - 15.5

        let midX = (hipX + ankleX) * 0.5
        let midY = (hipY + ankleY) * 0.5
        let kneeBend = 16.0 + 22.0 * (1.0 - downT) + max(0.0, fwdT) * 5.0
        let ctrlX = midX + kneeBend
        let ctrlY = midY - 3.0 + (1.0 - downT) * 4.0

        let sampleCount = 36
        var legPts: [CGPoint] = []
        legPts.reserveCapacity(sampleCount)
        var innerHW: [CGFloat] = []
        innerHW.reserveCapacity(sampleCount)
        var outerHW: [CGFloat] = []
        outerHW.reserveCapacity(sampleCount)

        let rHip: CGFloat = isFar ? 28.0 : 33.5
        let rAnk: CGFloat = isFar ? 18.5 : 20.5

        for i in 0..<sampleCount {
            let t = CGFloat(i) / CGFloat(sampleCount - 1)
            let mt = 1.0 - t
            let lx = mt * mt * hipX + 2.0 * mt * t * ctrlX + t * t * ankleX
            let ly = mt * mt * hipY + 2.0 * mt * t * ctrlY + t * t * ankleY
            legPts.append(CGPoint(x: lx, y: ly))
            let hw = rHip * (1.0 - t) + rAnk * t + 3.0 * sin(t * .pi)
            innerHW.append(hw)
            outerHW.append(hw + outlineW)
        }

        let pawCX = px + 8.5
        let pawCY = pedalTop - 12.5
        let pawRX: CGFloat = isFar ? 24.0 : 26.5
        let pawRY: CGFloat = isFar ? 12.5 : 13.5

        // Pass 1: 深棕外描边并集剪影（腿 + 踝 + 肉垫爪）
        let outerLegPath = makeTaperedRibbonPath(pts: legPts, halfWidths: outerHW)
        let raOut = rAnk + outlineW
        ctx.setFillColor(outlineCol)
        ctx.addPath(outerLegPath)
        ctx.fillPath()
        ctx.fillEllipse(in: CGRect(x: ankleX - raOut, y: ankleY - raOut, width: raOut * 2, height: raOut * 2))
        ctx.fillEllipse(in: CGRect(
            x: pawCX - pawRX - outlineW,
            y: pawCY - pawRY - outlineW,
            width: (pawRX + outlineW) * 2,
            height: (pawRY + outlineW) * 2
        ))

        // Pass 2: 浅杏毛内芯并集（自动消融腿与爪间内接缝，近侧腿髋顶无描边融入猫身）
        let furUnionPath = CGMutablePath()
        furUnionPath.addPath(makeTaperedRibbonPath(pts: legPts, halfWidths: innerHW))
        furUnionPath.addEllipse(in: CGRect(x: ankleX - rAnk, y: ankleY - rAnk, width: rAnk * 2, height: rAnk * 2))
        furUnionPath.addEllipse(in: CGRect(x: pawCX - pawRX, y: pawCY - pawRY, width: pawRX * 2, height: pawRY * 2))
        if !isFar {
            furUnionPath.addEllipse(in: CGRect(
                x: hipX - rHip - 2.0,
                y: hipY - 26.0,
                width: rHip * 2 + 1.0,
                height: 44.0
            ))
        }
        ctx.setFillColor(furCol)
        ctx.addPath(furUnionPath)
        ctx.fillPath()

        // Pass 3: 严格裁切在腿爪内芯中的白色小袜爪（自然柔和过渡，无分界黑线）
        let sockY = pedalTop - 29.0
        ctx.saveGState()
        ctx.addPath(furUnionPath)
        ctx.clip()
        let sockPath = CGMutablePath()
        sockPath.move(to: CGPoint(x: pawCX - 52.0, y: sockY - 3.5))
        sockPath.addCurve(
            to: CGPoint(x: pawCX + 52.0, y: sockY - 3.5),
            control1: CGPoint(x: pawCX - 14.0, y: sockY + 4.5),
            control2: CGPoint(x: pawCX + 14.0, y: sockY + 4.5)
        )
        sockPath.addLine(to: CGPoint(x: pawCX + 52.0, y: pedalTop + 14.0))
        sockPath.addLine(to: CGPoint(x: pawCX - 52.0, y: pedalTop + 14.0))
        sockPath.closeSubpath()
        ctx.setFillColor(pawCol)
        ctx.addPath(sockPath)
        ctx.fillPath()
        ctx.restoreGState()

        // Pass 4: 近侧腿 C1 相切弧形髋纹（随大腿抬落自然伸缩，还原原画插画笔触）
        if !isFar {
            let f0 = frontOutlinePoint(pts: legPts, innerHW: innerHW, idx: 0, outlineW: outlineW)
            let f3 = frontOutlinePoint(pts: legPts, innerHW: innerHW, idx: 3, outlineW: outlineW)
            var tx = f0.x - f3.x
            var ty = f0.y - f3.y
            let tLen = max(1e-4, hypot(tx, ty))
            tx /= tLen
            ty /= tLen
            let tip = CGPoint(x: f0.x + tx * 14.0 - 11.0, y: f0.y + ty * 14.0 - 8.0)

            ctx.setStrokeColor(outlineCol)
            ctx.setLineWidth(outlineW)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: f3)
            ctx.addCurve(
                to: tip,
                control1: CGPoint(x: f3.x + tx * 10.0, y: f3.y + ty * 10.0),
                control2: CGPoint(x: f0.x + tx * 12.0 - 2.0, y: f0.y + ty * 12.0 - 2.0)
            )
            ctx.strokePath()
        }

        // Pass 5: 白爪前端 2 道可爱弧形小爪纹
        ctx.setStrokeColor(outlineCol)
        ctx.setLineWidth(5.4)
        ctx.setLineCap(.round)
        let toes: [(CGFloat, CGFloat)] = [(6.5, 11.5), (16.5, 10.0)]
        for (txOff, hLen) in toes {
            ctx.beginPath()
            ctx.move(to: CGPoint(x: pawCX + txOff - 2.2, y: pedalTop - hLen))
            ctx.addCurve(
                to: CGPoint(x: pawCX + txOff + 0.5, y: pedalTop - 1.2),
                control1: CGPoint(x: pawCX + txOff + 0.5, y: pedalTop - hLen * 0.65),
                control2: CGPoint(x: pawCX + txOff + 1.2, y: pedalTop - hLen * 0.30)
            )
            ctx.strokePath()
        }

        ctx.restoreGState()
    }

    private static func makeTaperedRibbonPath(pts: [CGPoint], halfWidths: [CGFloat]) -> CGPath {
        let path = CGMutablePath()
        let n = pts.count
        guard n >= 2, halfWidths.count == n else { return path }
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        left.reserveCapacity(n)
        right.reserveCapacity(n)
        for i in 0..<n {
            let dx: CGFloat
            let dy: CGFloat
            if i == 0 {
                dx = pts[1].x - pts[0].x
                dy = pts[1].y - pts[0].y
            } else if i == n - 1 {
                dx = pts[n - 1].x - pts[n - 2].x
                dy = pts[n - 1].y - pts[n - 2].y
            } else {
                dx = pts[i + 1].x - pts[i - 1].x
                dy = pts[i + 1].y - pts[i - 1].y
            }
            let len = hypot(dx, dy)
            if len < 1e-4 { continue }
            let nx = -dy / len
            let ny = dx / len
            let hw = halfWidths[i]
            left.append(CGPoint(x: pts[i].x + nx * hw, y: pts[i].y + ny * hw))
            right.append(CGPoint(x: pts[i].x - nx * hw, y: pts[i].y - ny * hw))
        }
        guard let first = left.first else { return path }
        path.move(to: first)
        for p in left.dropFirst() { path.addLine(to: p) }
        for p in right.reversed() { path.addLine(to: p) }
        path.closeSubpath()
        return path
    }

    private static func frontOutlinePoint(
        pts: [CGPoint],
        innerHW: [CGFloat],
        idx: Int,
        outlineW: CGFloat
    ) -> CGPoint {
        let dx = pts[idx + 1].x - pts[idx].x
        let dy = pts[idx + 1].y - pts[idx].y
        let len = max(1e-4, hypot(dx, dy))
        let nx = dy / len
        let ny = -dx / len
        let off = innerHW[idx] + outlineW * 0.5
        return CGPoint(x: pts[idx].x + nx * off, y: pts[idx].y + ny * off)
    }

    // MARK: - 03_spring_sakura: 粉色樱花花瓣微光拖尾

    static func drawSakuraPetalTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(104.0, max(18.0, sleighLeft - trackX0 + 18.0))

        // 1. 两缕轻柔淡粉春风线（衬托樱花瓣随风飘荡）
        for wIdx in 0..<2 {
            let phase = (phaseTime * 2.2 + CGFloat(wIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let wxEnd = sleighLeft + 10.0 - phase * min(46.0, trailLen * 0.55)
            let wxStart = max(trackX0, wxEnd - 16.0)
            if wxEnd - wxStart > 4.0 {
                let wy = baseY + (wIdx == 0 ? 11.0 : 21.0) + sin(phaseTime * 4.8 + CGFloat(wIdx) * 2.0) * 1.8
                let wAlpha = sin(phase * .pi) * 0.36
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex(wIdx == 0 ? "#FFC2D6" : "#FFE2EC", alpha: wAlpha).cgColor)
                ctx.setLineWidth(1.0)
                ctx.setLineCap(.round)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: wxStart, y: wy))
                ctx.addQuadCurve(
                    to: CGPoint(x: wxEnd, y: wy + 1.2),
                    control: CGPoint(x: (wxStart + wxEnd) * 0.5, y: wy + 2.6)
                )
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 2. 14 枚纯正樱花瓣 + 少量五瓣小樱花（全粉白樱花系，去掉星星与绿点）
        let sakuraPalette: [NSColor] = trailColors.isEmpty
            ? [NSColor.fromHex("#FF8EB4"), NSColor.fromHex("#FFB7CE"), NSColor.fromHex("#FFD1E2"), NSColor.fromHex("#FFE6F0")]
            : trailColors
        let count = 14
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 1.95).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 10.0 - frac * trailLen
            if sx < trackX0 { continue }
            let breeze = sin(phaseTime * 3.8 + CGFloat(k) * 1.25) * 7.2
            let driftY = 14.0 + 7.5 * sin(CGFloat(k) * 1.9) + breeze * (0.45 + 0.55 * frac)
            let sy = max(baseY + 3.5, baseY + driftY)
            let fade = max(0.0, 1.0 - frac)
            let alpha = 0.95 * fade
            let col = sakuraPalette[k % sakuraPalette.count]
            let angle = phaseTime * (k % 2 == 0 ? 2.5 : -2.2) + CGFloat(k) * 1.05

            if k % 5 == 0 {
                // 每 5 枚穿插 1 朵清晰五瓣粉樱花
                drawMiniSakuraBlossom(ctx: ctx, cx: sx, cy: sy, r: 3.4 + 1.8 * fade, angle: angle * 0.55, alpha: alpha)
            } else {
                // 加大清晰 V 型缺口樱花花瓣（带粉红细描边与瓣心提亮）
                let petalSize = 3.8 + 2.4 * fade
                drawSakuraPetal(ctx: ctx, cx: sx, cy: sy, size: petalSize, angle: angle, color: col, alpha: alpha)
            }
        }
    }

    // MARK: - 03_spring_sakura: 终点满开樱花树（贴图 + 三态暖粉光晕 + 微风落瓣）

    static func drawSakuraTreeGoal(
        ctx: CGContext,
        goalSprite: CGImage?,
        goalHeight: CGFloat,
        centerX: CGFloat,
        baseY: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        let h = goalHeight
        let aspect: CGFloat = {
            if let cg = goalSprite, cg.height > 0 { return CGFloat(cg.width) / CGFloat(cg.height) }
            return 1.01
        }()
        let w = min(58.0, h * aspect)
        let drawH = w / aspect
        // 大樱花树略向左移 7pt 防右边缘裁切，草地底座轻贴进度轨道
        let treeX = centerX - 7.0
        let treeBaseY = baseY - 2.5
        let glowCenterY = treeBaseY + drawH * 0.62

        ctx.saveGState()

        // 1. 樱花树背后三态柔和樱粉光晕
        let haloR: CGFloat = level == .red ? (32.0 + 4.5 * sin(phaseTime * 7.2))
            : (level == .yellow ? (26.0 + 3.0 * sin(phaseTime * 4.2)) : 20.5)
        let haloAlpha: CGFloat = level == .red ? 0.68 : (level == .yellow ? 0.50 : 0.34)
        let haloComps: [CGFloat] = level == .red
            ? [1.0, 0.72, 0.84, haloAlpha, 1.0, 0.42, 0.62, 0.0]
            : (level == .yellow
                ? [1.0, 0.85, 0.78, haloAlpha, 1.0, 0.62, 0.75, 0.0]
                : [1.0, 0.82, 0.89, haloAlpha, 0.68, 0.90, 0.72, 0.0])
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: haloComps, locations: [0, 1], count: 2) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: treeX, y: glowCenterY),
                startRadius: 2.0,
                endCenter: CGPoint(x: treeX, y: glowCenterY),
                endRadius: haloR,
                options: []
            )
        }

        // 2. 樱花树主体（轻柔春风微曳，满格时轻微欢快脉动）
        let swayDeg: CGFloat = level == .red ? (2.6 * sin(phaseTime * 4.8)) : (1.3 * sin(phaseTime * 2.1))
        let bounceScale: CGFloat = level == .red ? (1.0 + 0.04 * abs(sin(phaseTime * 6.8))) : 1.0
        ctx.saveGState()
        ctx.translateBy(x: treeX, y: treeBaseY)
        ctx.rotate(by: swayDeg * .pi / 180.0)
        ctx.scaleBy(x: bounceScale, y: bounceScale)
        if let cg = goalSprite {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: 0, width: w, height: drawH))
        } else {
            drawFallbackSakuraTree(ctx: ctx, w: w, h: drawH)
        }
        ctx.restoreGState()

        // 3. 树冠花间轻柔微光 + 缓缓飘落的樱花花瓣
        let glints: [(CGFloat, CGFloat, CGFloat)] = [
            (-w * 0.24, drawH * 0.76, 0.0),
            ( w * 0.08, drawH * 0.86, 1.9),
            ( w * 0.25, drawH * 0.64, 3.8),
        ]
        let glintSpeed: CGFloat = level == .red ? 7.5 : (level == .yellow ? 4.6 : 2.8)
        for (gx, gy, ph) in glints {
            let p = max(0.0, sin(phaseTime * glintSpeed + ph))
            if p < 0.2 { continue }
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex("#FFF6FA", alpha: 0.88 * p).cgColor)
            drawStar4(ctx: ctx, cx: treeX + gx, cy: treeBaseY + gy, r: 1.4 + 1.6 * p)
            ctx.restoreGState()
        }

        let ambientCount = level == .red ? 7 : (level == .yellow ? 5 : 4)
        let fallDur: CGFloat = 2.6
        for i in 0..<ambientCount {
            let t = ((phaseTime + CGFloat(i) * (fallDur / CGFloat(ambientCount)))
                .truncatingRemainder(dividingBy: fallDur)) / fallDur
            let startX = treeX + (CGFloat(i % 3) - 1.0) * (w * 0.30)
            let px = startX - 11.0 * t + sin(t * 6.2 + CGFloat(i) * 1.7) * 4.5
            let py = treeBaseY + drawH * 0.84 - t * (drawH * 0.76)
            let fade = t < 0.15 ? (t / 0.15) : (t > 0.72 ? max(0.0, (1.0 - t) / 0.28) : 1.0)
            let col = i % 2 == 0 ? NSColor.fromHex("#FFB7CE") : NSColor.fromHex("#FFDCE8")
            drawSakuraPetal(ctx: ctx, cx: px, cy: py, size: 2.7, angle: t * 5.2 + CGFloat(i), color: col, alpha: 0.88 * fade)
        }

        ctx.restoreGState()
    }

    private static func drawFallbackSakuraTree(ctx: CGContext, w: CGFloat, h: CGFloat) {
        ctx.setFillColor(NSColor.fromHex("#6D4C41").cgColor)
        ctx.fill(CGRect(x: -w * 0.10, y: 0, width: w * 0.20, height: h * 0.45))
        ctx.setFillColor(NSColor.fromHex("#FFB7CE").cgColor)
        ctx.fillEllipse(in: CGRect(x: -w * 0.46, y: h * 0.34, width: w * 0.92, height: h * 0.62))
    }

    // MARK: - 03_spring_sakura: 100% 满格漫天樱花雨与粉绿春风礼花

    static func drawSakuraRainCelebration(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        // 1. 柔和粉白嫩绿春季礼花绽放
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (goalX - 10.0,  baseY + 46.0, 0.00, 23.0, [NSColor.fromHex("#FF8FB1"), NSColor.fromHex("#FFD6E4"), NSColor.fromHex("#FFF5F8")]),
            (goalX - 66.0,  baseY + 48.0, 0.22, 21.0, [NSColor.fromHex("#FFB7CE"), NSColor.fromHex("#9AE6A0"), NSColor.fromHex("#FFF5F8")]),
            (goalX - 120.0, baseY + 42.0, 0.46, 19.0, [NSColor.fromHex("#FF9EBB"), NSColor.fromHex("#FFE3EE"), NSColor.fromHex("#A8E6A3")]),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.75)

        // 2. 漫天樱花雨（从右上方樱花树到小猫上方随春风斜向飘落）
        let rainSpan = max(160.0, (goalX - runnerX) + 120.0)
        let rainDur: CGFloat = 2.4
        let palette = [
            NSColor.fromHex("#FF8FB1"),
            NSColor.fromHex("#FFB7CE"),
            NSColor.fromHex("#FFD6E4"),
            NSColor.fromHex("#FFF2F6"),
            NSColor.fromHex("#A8E6A3"),
        ]
        for i in 0..<24 {
            let phaseOff = CGFloat(i) * 0.137
            let t = ((celebrationTime + phaseOff).truncatingRemainder(dividingBy: rainDur)) / rainDur
            let seedX = CGFloat((i * 53 + 17) % 100) / 100.0
            let startX = goalX + 22.0 - seedX * rainSpan
            let windDrift = -36.0 * t + sin(t * 7.2 + CGFloat(i) * 1.4) * 7.5
            let px = startX + windDrift
            let py = baseY + 66.0 - t * 64.0
            let fade = t < 0.12 ? (t / 0.12) : (t > 0.78 ? max(0.0, (1.0 - t) / 0.22) : 1.0)
            let col = palette[i % palette.count]
            let spin = phaseTime * (i % 2 == 0 ? 3.2 : -2.7) + CGFloat(i) * 0.8

            if i % 6 == 0 {
                drawMiniSakuraBlossom(ctx: ctx, cx: px, cy: py, r: 3.3, angle: spin * 0.5, alpha: 0.92 * fade)
            } else {
                let sz: CGFloat = 2.8 + CGFloat(i % 3) * 0.75
                drawSakuraPetal(ctx: ctx, cx: px, cy: py, size: sz, angle: spin, color: col, alpha: 0.92 * fade)
            }
        }
    }

    // MARK: - Sakura Petal & Blossom Primitives

    static func drawSakuraPetal(
        ctx: CGContext,
        cx: CGFloat,
        cy: CGFloat,
        size: CGFloat,
        angle: CGFloat,
        color: NSColor,
        alpha: CGFloat
    ) {
        guard alpha > 0.04 else { return }
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        let s = size
        ctx.beginPath()
        // 经典樱花深 V 缺口心形花瓣轮廓（宽瓣圆润 + 明显尖端缺口，小尺寸也一眼可辨）
        ctx.move(to: CGPoint(x: 0, y: -s))
        ctx.addCurve(
            to: CGPoint(x: s * 0.42, y: s * 0.88),
            control1: CGPoint(x: s * 1.08, y: -s * 0.42),
            control2: CGPoint(x: s * 1.10, y: s * 0.52)
        )
        ctx.addLine(to: CGPoint(x: 0, y: s * 0.36))
        ctx.addLine(to: CGPoint(x: -s * 0.42, y: s * 0.88))
        ctx.addCurve(
            to: CGPoint(x: 0, y: -s),
            control1: CGPoint(x: -s * 1.10, y: s * 0.52),
            control2: CGPoint(x: -s * 1.08, y: -s * 0.42)
        )
        ctx.closePath()
        ctx.setFillColor(color.withAlphaComponent(alpha).cgColor)
        ctx.fillPath()

        // 细玫瑰粉轮廓描边（浅色/深色背景都清晰立体）
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0, y: -s))
        ctx.addCurve(
            to: CGPoint(x: s * 0.42, y: s * 0.88),
            control1: CGPoint(x: s * 1.08, y: -s * 0.42),
            control2: CGPoint(x: s * 1.10, y: s * 0.52)
        )
        ctx.addLine(to: CGPoint(x: 0, y: s * 0.36))
        ctx.addLine(to: CGPoint(x: -s * 0.42, y: s * 0.88))
        ctx.addCurve(
            to: CGPoint(x: 0, y: -s),
            control1: CGPoint(x: -s * 1.10, y: s * 0.52),
            control2: CGPoint(x: -s * 1.08, y: -s * 0.42)
        )
        ctx.closePath()
        ctx.setStrokeColor(NSColor.fromHex("#E66793", alpha: alpha * 0.72).cgColor)
        ctx.setLineWidth(0.55)
        ctx.strokePath()

        // 花瓣基部淡白粉色高光脉纹
        ctx.setStrokeColor(NSColor.fromHex("#FFF6FA", alpha: alpha * 0.65).cgColor)
        ctx.setLineWidth(0.5)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0, y: -s * 0.62))
        ctx.addLine(to: CGPoint(x: 0, y: s * 0.10))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawMiniSakuraBlossom(
        ctx: CGContext,
        cx: CGFloat,
        cy: CGFloat,
        r: CGFloat,
        angle: CGFloat,
        alpha: CGFloat
    ) {
        guard alpha > 0.05 else { return }
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        for p in 0..<5 {
            let a = CGFloat(p) * (2.0 * .pi / 5.0)
            let px = cos(a) * r * 0.55
            let py = sin(a) * r * 0.55
            drawSakuraPetal(ctx: ctx, cx: px, cy: py, size: r * 0.55, angle: a - .pi * 0.5, color: NSColor.fromHex("#FFB7CE"), alpha: alpha)
        }
        ctx.setFillColor(NSColor.fromHex("#FFE082", alpha: alpha).cgColor)
        ctx.fillEllipse(in: CGRect(x: -r * 0.24, y: -r * 0.24, width: r * 0.48, height: r * 0.48))
        ctx.restoreGState()
    }
}
