import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 04_dragon_boat: 白色水波涟漪与飞溅浪花拖尾

    static func drawDragonBoatWaterTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(108.0, max(20.0, sleighLeft - trackX0 + 26.0))

        // 1. 三道起伏流动的翡翠青 / 冰白船尾水波涟漪线
        for wIdx in 0..<3 {
            let phase = (phaseTime * 2.4 + CGFloat(wIdx) * 0.34).truncatingRemainder(dividingBy: 1.0)
            let wxEnd = sleighLeft + 24.0 - phase * min(64.0, trailLen * 0.68)
            let segLen: CGFloat = 20.0 + CGFloat(wIdx) * 4.0
            let wxStart = max(trackX0, wxEnd - segLen)
            if wxEnd - wxStart > 5.0 {
                let wy = baseY + 3.0 + CGFloat(wIdx) * 3.8 + sin(phaseTime * 6.0 + CGFloat(wIdx) * 2.1) * 1.4
                let wAlpha = sin(phase * .pi) * (wIdx == 0 ? 0.72 : (wIdx == 1 ? 0.56 : 0.40))
                let colHex = wIdx == 0 ? "#FFFFFF" : (wIdx == 1 ? "#8EF2E2" : "#48CAE4")
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex(colHex, alpha: wAlpha).cgColor)
                ctx.setLineWidth(wIdx == 0 ? 1.55 : 1.15)
                ctx.setLineCap(.round)
                ctx.beginPath()
                let midX = (wxStart + wxEnd) * 0.5
                ctx.move(to: CGPoint(x: wxStart, y: wy))
                ctx.addQuadCurve(
                    to: CGPoint(x: midX, y: wy + 1.8),
                    control: CGPoint(x: (wxStart + midX) * 0.5, y: wy - 2.2)
                )
                ctx.addQuadCurve(
                    to: CGPoint(x: wxEnd, y: wy),
                    control: CGPoint(x: (midX + wxEnd) * 0.5, y: wy + 3.6)
                )
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 2. 14 枚划桨溅起的白色水花泡、水滴与鎏金微光点
        let pal: [NSColor] = trailColors.isEmpty
            ? [NSColor.fromHex("#FFFFFF"), NSColor.fromHex("#B8F2E6"), NSColor.fromHex("#48CAE4"), NSColor.fromHex("#FFE082")]
            : trailColors
        let count = 14
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 2.35).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 22.0 - frac * trailLen
            if sx < trackX0 { continue }
            let arcY = sin(frac * .pi) * (6.5 + CGFloat(k % 3) * 3.2)
            let rippleY = sin(phaseTime * 5.6 + CGFloat(k) * 1.4) * 2.6
            let sy = max(baseY + 2.2, baseY + 5.0 + arcY + rippleY)
            let fade = max(0.0, 1.0 - frac)
            let alpha = 0.90 * fade
            let col = pal[k % pal.count]

            ctx.saveGState()
            if k % 4 == 0 {
                // 划桨激起的银金闪光水星
                ctx.setFillColor(col.withAlphaComponent(alpha).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy + 1.2, r: 2.2 + 1.4 * fade)
            } else if k % 3 == 0 {
                // 晶莹镂空小水泡
                let br = 1.6 + 1.4 * fade
                ctx.setFillColor(NSColor.fromHex("#E0FBFC", alpha: alpha * 0.35).cgColor)
                ctx.fillEllipse(in: CGRect(x: sx - br, y: sy - br, width: br * 2, height: br * 2))
                ctx.setStrokeColor(col.withAlphaComponent(alpha * 0.92).cgColor)
                ctx.setLineWidth(0.85)
                ctx.strokeEllipse(in: CGRect(x: sx - br, y: sy - br, width: br * 2, height: br * 2))
            } else {
                // 飞溅水滴
                drawWaterDrop(ctx: ctx, cx: sx, cy: sy, r: 1.4 + 1.1 * fade, angle: -0.55 - frac * 0.4, color: col, alpha: alpha)
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 04_dragon_boat & 02_spring_festival 共用: 船底/锦鲤底双层滚动浪花（后层碧浪垫 + 前景翻涌白浪与破浪水花）

    static func drawDragonBoatWaveUnderlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        phaseTime: CGFloat,
        xStartFrac: CGFloat = 0.08,
        xEndFrac: CGFloat = 0.93,
        crestBaseOffset: CGFloat = 6.4
    ) {
        let xStart = x + w * xStartFrac
        let xEnd = x + w * xEndFrac
        let span = max(24.0, xEnd - xStart)
        let speed = 3.8 + 3.4 * swimEnergy
        let flow = phaseTime * speed
        let waveBottom = max(baseY - 0.5, y + h * 0.02 - 2.0)
        let crestBase = baseY + crestBaseOffset + 0.9 * swimEnergy
        let steps = 24

        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: CGPoint(x: xStart, y: waveBottom))
        for i in 0...steps {
            let u = CGFloat(i) / CGFloat(steps)
            let env = sin(u * .pi)
            let px = xStart + span * u
            let w1 = sin(u * .pi * 5.2 + flow) * (1.8 + 0.8 * swimEnergy)
            let w2 = cos(u * .pi * 8.6 + flow * 1.35) * 0.75
            let py = waveBottom + (crestBase - waveBottom + w1 + w2) * pow(env, 0.55)
            ctx.addLine(to: CGPoint(x: px, y: py))
        }
        ctx.addLine(to: CGPoint(x: xEnd, y: waveBottom))
        ctx.closePath()
        ctx.clip()

        let comps: [CGFloat] = [
            0.00, 0.58, 0.58, 0.68,
            0.14, 0.78, 0.78, 0.54,
            0.55, 0.94, 0.96, 0.16,
        ]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: comps, locations: [0.0, 0.55, 1.0], count: 3) {
            ctx.drawLinearGradient(
                g,
                start: CGPoint(x: xStart, y: waveBottom),
                end: CGPoint(x: xStart, y: crestBase + 3.2),
                options: []
            )
        }
        ctx.restoreGState()
    }

    static func drawDragonBoatWaveOverlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        phaseTime: CGFloat,
        xStartFrac: CGFloat = 0.11,
        xEndFrac: CGFloat = 0.94,
        crestBaseHeight: CGFloat = 5.4,
        splashXs: [CGFloat] = [0.250, 0.376, 0.501],
        bowXFrac: CGFloat = 0.875
    ) {
        let xStart = x + w * xStartFrac
        let xEnd = x + w * xEndFrac
        let span = max(24.0, xEnd - xStart)
        let speed = 4.6 + 3.8 * swimEnergy
        let flow = phaseTime * speed
        let waveBottom = max(baseY - 0.6, y + h * 0.01 - 2.2)
        let crestH: CGFloat = crestBaseHeight + 1.1 * swimEnergy
        let steps = 26

        // 1. 前景半透明碧蓝波峰条 + 顶部亮白滚动泡沫弧线（让船底与三桨自然切入水面）
        var pts: [CGPoint] = []
        pts.reserveCapacity(steps + 1)
        for i in 0...steps {
            let u = CGFloat(i) / CGFloat(steps)
            let env = sin(u * .pi)
            let px = xStart + span * u
            let ripple = sin(u * .pi * 6.4 + flow) * (1.5 + 0.75 * swimEnergy)
                + sin(u * .pi * 11.0 + flow * 1.45) * 0.55
            let py = waveBottom + (crestH + ripple) * pow(env, 0.50)
            pts.append(CGPoint(x: px, y: py))
        }

        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: CGPoint(x: xStart, y: waveBottom))
        for pt in pts { ctx.addLine(to: pt) }
        ctx.addLine(to: CGPoint(x: xEnd, y: waveBottom))
        ctx.closePath()
        ctx.clip()
        let fgComps: [CGFloat] = [
            0.05, 0.70, 0.80, 0.62,
            0.48, 0.90, 0.96, 0.42,
            0.92, 0.99, 1.00, 0.15,
        ]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: fgComps, locations: [0.0, 0.6, 1.0], count: 3) {
            ctx.drawLinearGradient(
                g,
                start: CGPoint(x: xStart, y: waveBottom),
                end: CGPoint(x: xStart, y: waveBottom + crestH + 2.5),
                options: []
            )
        }
        ctx.restoreGState()

        // 浪脊亮白泡沫弧线
        ctx.saveGState()
        ctx.setStrokeColor(NSColor.fromHex("#FFFFFF", alpha: 0.78).cgColor)
        ctx.setLineWidth(1.35)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.beginPath()
        for (idx, pt) in pts.enumerated() {
            if idx == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
        }
        ctx.strokePath()
        ctx.restoreGState()

        // 2. 桨叶 / 鱼鳍入水处的同步白浪小水花
        for (idx, ox) in splashXs.enumerated() {
            let p = (phaseTime * (1.8 + 1.3 * swimEnergy) + CGFloat(idx) * 0.14).truncatingRemainder(dividingBy: 1.0)
            let sx = x + w * ox
            let sy = baseY + 3.2
            let alpha = sin(p * .pi) * (0.55 + 0.35 * swimEnergy)
            if alpha > 0.06 {
                let rad = 2.4 + 3.2 * p
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex("#FFFFFF", alpha: alpha).cgColor)
                ctx.setLineWidth(1.0)
                ctx.beginPath()
                ctx.addArc(center: CGPoint(x: sx, y: sy), radius: rad, startAngle: 0.15 * .pi, endAngle: 0.85 * .pi, clockwise: false)
                ctx.strokePath()
                // 飞溅小白珠
                let dx = sx - 1.5 - 3.0 * p
                let dy = sy + 2.0 + sin(p * .pi) * (3.2 + 1.8 * swimEnergy)
                ctx.setFillColor(NSColor.fromHex("#E0FBFC", alpha: alpha).cgColor)
                ctx.fillEllipse(in: CGRect(x: dx - 1.1, y: dy - 1.1, width: 2.2, height: 2.2))
                ctx.restoreGState()
            }
        }

        // 3. 船头 / 鱼头破浪卷花与飞溅水滴
        let bowX = x + w * bowXFrac
        let bowY = baseY + 5.2
        let bowPulse = 0.5 + 0.5 * sin(phaseTime * (6.2 + 2.8 * swimEnergy))
        ctx.saveGState()
        ctx.setStrokeColor(NSColor.fromHex("#FFFFFF", alpha: 0.72 + 0.22 * bowPulse).cgColor)
        ctx.setLineWidth(1.35)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: bowX - 2.5, y: bowY - 1.5))
        ctx.addQuadCurve(
            to: CGPoint(x: bowX + 5.0 + 1.5 * bowPulse, y: bowY + 3.2 + 1.6 * swimEnergy),
            control: CGPoint(x: bowX + 4.8, y: bowY - 1.4)
        )
        ctx.strokePath()
        for k in 0..<2 {
            let dp = (phaseTime * (2.2 + 1.5 * swimEnergy) + CGFloat(k) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let dAlpha = sin(dp * .pi) * (0.65 + 0.30 * swimEnergy)
            let dx = bowX + 2.5 + dp * (5.5 + 2.5 * swimEnergy)
            let dy = bowY + 2.0 + sin(dp * .pi) * (5.2 + 2.2 * swimEnergy) + CGFloat(k) * 1.4
            drawWaterDrop(ctx: ctx, cx: dx, cy: dy, r: 1.35, angle: -0.45, color: NSColor.fromHex(k == 0 ? "#FFFFFF" : "#90E0EF"), alpha: dAlpha)
        }
        ctx.restoreGState()
    }

    // MARK: - 04_dragon_boat: 终点立式红鼓 & 翠绿大粽子（平时即常驻高对比度闪亮效果）

    static func drawDragonBoatGoal(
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
            return 0.82
        }()
        let w = min(52.0, h * aspect)
        let drawH = w / aspect
        // 向左微移 6.0pt 防止右侧浪峰与红绸贴近右缘裁切，底部浪花紧贴进度轨
        let goalX = centerX - 6.0
        let goalBaseY = baseY - 1.5
        let glowCenterY = goalBaseY + drawH * 0.56

        ctx.saveGState()

        // 1. 背后常驻呼吸翡翠暖金光晕（绿灯平时即显眼发亮，黄/红递增强度）
        let haloBreath = 0.5 + 0.5 * sin(phaseTime * (level == .red ? 7.8 : (level == .yellow ? 4.8 : 3.0)))
        let haloR: CGFloat = level == .red ? (33.0 + 5.0 * haloBreath)
            : (level == .yellow ? (27.5 + 3.8 * haloBreath) : (23.0 + 3.4 * haloBreath))
        let haloAlpha: CGFloat = level == .red ? 0.72 : (level == .yellow ? 0.56 : (0.36 + 0.12 * haloBreath))
        let haloComps: [CGFloat] = level == .red
            ? [1.0, 0.86, 0.34, haloAlpha, 1.0, 0.32, 0.24, 0.0]
            : (level == .yellow
                ? [1.0, 0.90, 0.42, haloAlpha, 0.18, 0.84, 0.72, 0.0]
                : [1.0, 0.92, 0.55, haloAlpha, 0.10, 0.82, 0.74, 0.0])
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: haloComps, locations: [0, 1], count: 2) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: goalX, y: glowCenterY),
                startRadius: 2.0,
                endCenter: CGPoint(x: goalX, y: glowCenterY),
                endRadius: haloR,
                options: []
            )
        }

        // 2. 底部水面常驻银金波光涟漪（平时即轻微荡漾发亮）
        for rIdx in 0..<2 {
            let rp = (phaseTime * 0.95 + CGFloat(rIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let rw = w * (0.42 + 0.46 * rp)
            let ra = sin(rp * .pi) * (level == .red ? 0.75 : 0.48)
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(rIdx == 0 ? "#A8F9EE" : "#FFE082", alpha: ra).cgColor)
            ctx.setLineWidth(1.0)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: goalX - rw, y: goalBaseY + 2.2))
            ctx.addQuadCurve(
                to: CGPoint(x: goalX + rw, y: goalBaseY + 2.2),
                control: CGPoint(x: goalX, y: goalBaseY - 1.2)
            )
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 3. 终点贴图主体（平时轻幅微摆；100% 满格触发擂鼓节奏双拍弹跳）
        let swayDeg: CGFloat = level == .red ? (2.6 * sin(phaseTime * 7.4)) : (1.1 * sin(phaseTime * 2.4))
        let drumBeat = pow(max(0.0, sin(phaseTime * 9.0)), 4.0)
        let bounceScale: CGFloat = level == .red ? (1.0 + 0.068 * drumBeat) : 1.0
        ctx.saveGState()
        ctx.translateBy(x: goalX, y: goalBaseY)
        ctx.rotate(by: swayDeg * .pi / 180.0)
        ctx.scaleBy(x: bounceScale, y: bounceScale)
        if let cg = goalSprite {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: 0, width: w, height: drawH))
        } else {
            drawFallbackDragonBoatGoal(ctx: ctx, w: w, h: drawH)
        }
        ctx.restoreGState()

        // 4. 鼓顶金钉主星冠独立常驻耀眼星芒（平时即明显呼吸闪烁）
        let finialX = goalX - w * 0.020
        let finialY = goalBaseY + drawH * 0.960
        let finialWave = pow(0.5 + 0.5 * sin(phaseTime * (level == .red ? 8.6 : 4.2)), 1.9)
        let finialHaloR: CGFloat = (level == .red ? 13.5 : 9.8) + 4.2 * finialWave
        let fComps: [CGFloat] = [1.0, 0.96, 0.65, 0.32 + 0.52 * finialWave, 1.0, 0.78, 0.22, 0.0]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: fComps, locations: [0, 1], count: 2) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: finialX, y: finialY),
                startRadius: 0.6,
                endCenter: CGPoint(x: finialX, y: finialY),
                endRadius: finialHaloR,
                options: []
            )
        }
        ctx.saveGState()
        ctx.setFillColor(NSColor.fromHex("#FFFDE7", alpha: 0.55 + 0.45 * finialWave).cgColor)
        drawStar4(ctx: ctx, cx: finialX, cy: finialY, r: 3.4 + 4.0 * finialWave)
        ctx.restoreGState()

        // 5. 10 颗高对比度常驻闪烁星光珠（精准对齐红鼓鼓面、金鼓钉、红绸扣、鼓槌头、双粽与碧蓝浪峰）
        let sparkles: [(CGFloat, CGFloat, NSColor, CGFloat)] = [
            (-0.18, 0.86, NSColor.fromHex("#FFF59D"), 0.3),  // 鼓面高光
            ( 0.09, 0.92, NSColor.fromHex("#FFD644"), 1.2),  // 金鼓钉上
            ( 0.18, 0.77, NSColor.fromHex("#FFE066"), 2.1),  // 金鼓钉中
            ( 0.17, 0.64, NSColor.fromHex("#FFD644"), 3.0),  // 金鼓钉下
            ( 0.28, 0.69, NSColor.fromHex("#FF8A65"), 3.9),  // 红绸金扣
            (-0.16, 0.67, NSColor.fromHex("#FFF176"), 0.9),  // 鼓槌头高光
            (-0.20, 0.34, NSColor.fromHex("#69F0AE"), 2.5),  // 左香粽翠叶高光
            (-0.02, 0.27, NSColor.fromHex("#FFE082"), 3.6),  // 右香粽金丝高光
            (-0.41, 0.39, NSColor.fromHex("#80F5FF"), 4.6),  // 左侧浪峰白沫
            ( 0.42, 0.34, NSColor.fromHex("#FFFFFF"), 5.5),  // 右侧浪峰白沫
        ]
        let flashSpeed: CGFloat = level == .red ? 8.6 : (level == .yellow ? 5.8 : 4.0)
        for (nx, ny, col, ph) in sparkles {
            let sx = goalX + nx * w
            let sy = goalBaseY + ny * drawH
            let raw = 0.5 + 0.5 * sin(phaseTime * flashSpeed + ph)
            let twinkle = pow(raw, 2.3)

            // 暗态保留晶莹微光点，亮态绽放彩色外晕 + 纯白核心 + 四芒星芒
            let glowR: CGFloat = 2.4 + 4.8 * twinkle
            let cRGB = col.usingColorSpace(.deviceRGB) ?? col
            let glowComps: [CGFloat] = [
                cRGB.redComponent, cRGB.greenComponent, cRGB.blueComponent, 0.14 + 0.72 * twinkle,
                cRGB.redComponent, cRGB.greenComponent, cRGB.blueComponent, 0.0,
            ]
            if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: glowComps, locations: [0, 1], count: 2) {
                ctx.drawRadialGradient(
                    g,
                    startCenter: CGPoint(x: sx, y: sy),
                    startRadius: 0.4,
                    endCenter: CGPoint(x: sx, y: sy),
                    endRadius: glowR,
                    options: []
                )
            }

            ctx.saveGState()
            let dotR: CGFloat = 0.75 + 1.05 * twinkle
            ctx.setFillColor(col.withAlphaComponent(0.32 + 0.65 * twinkle).cgColor)
            ctx.fillEllipse(in: CGRect(x: sx - dotR, y: sy - dotR, width: dotR * 2, height: dotR * 2))

            if twinkle > 0.30 {
                let starAlpha = min(1.0, (twinkle - 0.30) / 0.55)
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.95 * starAlpha).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: 1.8 + 3.1 * starAlpha)
            }
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawFallbackDragonBoatGoal(ctx: CGContext, w: CGFloat, h: CGFloat) {
        ctx.setFillColor(NSColor.fromHex("#FFD166").cgColor)
        ctx.fill(CGRect(x: -w * 0.16, y: 0, width: 3.2, height: h * 0.92))
        ctx.setFillColor(NSColor.fromHex("#E63946").cgColor)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -w * 0.10, y: h * 0.85))
        ctx.addLine(to: CGPoint(x: w * 0.42, y: h * 0.74))
        ctx.addLine(to: CGPoint(x: -w * 0.10, y: h * 0.56))
        ctx.closePath()
        ctx.fillPath()
    }

    // MARK: - 04_dragon_boat: 100% 满格冲线彩色水花烟花与金粽浪花喷泉

    static func drawDragonBoatCelebration(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        let tx = goalX - 6.0

        // 1. 鼓心红金声波震荡环（三层同心擂鼓音波向外扩散）
        let ringDur: CGFloat = 1.15
        let ringCols = ["#FF4D4F", "#FFE066", "#48E5C2"]
        for rIdx in 0..<3 {
            let rt = ((celebrationTime + CGFloat(rIdx) * 0.38).truncatingRemainder(dividingBy: ringDur)) / ringDur
            let rr = 6.0 + (1.0 - pow(1.0 - rt, 2.4)) * 31.0
            let ra = max(0.0, (1.0 - rt) * 0.86)
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(ringCols[rIdx], alpha: ra).cgColor)
            ctx.setLineWidth(2.2 * (1.0 - rt) + 0.65)
            ctx.strokeEllipse(in: CGRect(x: (tx - 5.0) - rr, y: (baseY + 34.0) - rr, width: rr * 2, height: rr * 2))
            ctx.restoreGState()
        }

        // 2. 4 朵横铺 150pt 的大型冲线翡翠/鎏金/朱红彩色水花烟花（严格控顶防 82pt 截顶）
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (tx - 6.0,   baseY + 46.0, 0.00, 24.0, [NSColor.fromHex("#00E5B0"), NSColor.fromHex("#FFD166"), NSColor.fromHex("#FFFFFF")]),
            (tx - 52.0,  baseY + 47.0, 0.18, 22.0, [NSColor.fromHex("#FF5252"), NSColor.fromHex("#FFE066"), NSColor.fromHex("#48CAE4")]),
            (tx - 102.0, baseY + 44.0, 0.36, 21.0, [NSColor.fromHex("#48CAE4"), NSColor.fromHex("#A8F9EE"), NSColor.fromHex("#FFD166")]),
            (tx - 148.0, baseY + 41.0, 0.54, 19.0, [NSColor.fromHex("#00C49A"), NSColor.fromHex("#FF6B6B"), NSColor.fromHex("#FFFFFF")]),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.55)

        // 3. 14 枚冲线双向飞溅彩色水花浪珠 + 迷你翠绿小香粽喷泉
        let fountainDur: CGFloat = 1.65
        let splashCols = [
            NSColor.fromHex("#48CAE4"),
            NSColor.fromHex("#00E5B0"),
            NSColor.fromHex("#FFFFFF"),
            NSColor.fromHex("#FFD166"),
            NSColor.fromHex("#FF5252"),
        ]
        for i in 0..<14 {
            let phaseOff = CGFloat(i) * 0.12
            let t = ((celebrationTime + phaseOff).truncatingRemainder(dividingBy: fountainDur)) / fountainDur
            let dir: CGFloat = (i % 3 == 0) ? 1.0 : -1.0
            let spread = 16.0 + CGFloat((i * 19) % 58)
            let vx = dir * spread
            let vy: CGFloat = 48.0 + CGFloat((i * 13) % 26)
            let gravity: CGFloat = 68.0
            let px = tx + vx * t
            let py = max(baseY + 2.0, baseY + 12.0 + vy * t - 0.5 * gravity * t * t)
            let fade = t < 0.12 ? (t / 0.12) : (t > 0.72 ? max(0.0, (1.0 - t) / 0.28) : 1.0)
            let col = splashCols[i % splashCols.count]

            if i % 5 == 0 {
                // 迷你翠绿金丝小香粽
                drawMiniZongzi(ctx: ctx, cx: px, cy: py, size: 4.8, angle: phaseTime * 3.0 + CGFloat(i), alpha: 0.94 * fade)
            } else {
                let ang = atan2(vy - gravity * t, vx) - .pi * 0.5
                drawWaterDrop(ctx: ctx, cx: px, cy: py, r: 2.3 + CGFloat(i % 2) * 0.9, angle: ang, color: col, alpha: 0.92 * fade)
            }
        }
    }

    // MARK: - Water Drop & Mini Zongzi Primitives

    private static func drawWaterDrop(
        ctx: CGContext,
        cx: CGFloat,
        cy: CGFloat,
        r: CGFloat,
        angle: CGFloat,
        color: NSColor,
        alpha: CGFloat
    ) {
        guard alpha > 0.04 else { return }
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0, y: r * 1.45))
        ctx.addCurve(
            to: CGPoint(x: 0, y: -r),
            control1: CGPoint(x: r * 1.15, y: r * 0.2),
            control2: CGPoint(x: r * 1.05, y: -r)
        )
        ctx.addCurve(
            to: CGPoint(x: 0, y: r * 1.45),
            control1: CGPoint(x: -r * 1.05, y: -r),
            control2: CGPoint(x: -r * 1.15, y: r * 0.2)
        )
        ctx.closePath()
        ctx.setFillColor(color.withAlphaComponent(alpha).cgColor)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawMiniZongzi(
        ctx: CGContext,
        cx: CGFloat,
        cy: CGFloat,
        size: CGFloat,
        angle: CGFloat,
        alpha: CGFloat
    ) {
        guard alpha > 0.05 else { return }
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        let s = size
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0, y: s))
        ctx.addQuadCurve(to: CGPoint(x: s * 0.92, y: -s * 0.65), control: CGPoint(x: s * 0.85, y: s * 0.25))
        ctx.addQuadCurve(to: CGPoint(x: -s * 0.92, y: -s * 0.65), control: CGPoint(x: 0, y: -s * 0.98))
        ctx.addQuadCurve(to: CGPoint(x: 0, y: s), control: CGPoint(x: -s * 0.85, y: s * 0.25))
        ctx.closePath()
        ctx.setFillColor(NSColor.fromHex("#2EB85C", alpha: alpha).cgColor)
        ctx.fillPath()
        ctx.setStrokeColor(NSColor.fromHex("#3E1E12", alpha: alpha * 0.85).cgColor)
        ctx.setLineWidth(0.7)
        ctx.strokePath()
        // 金丝捆绳
        ctx.setStrokeColor(NSColor.fromHex("#FFD166", alpha: alpha).cgColor)
        ctx.setLineWidth(0.85)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -s * 0.68, y: -s * 0.12))
        ctx.addLine(to: CGPoint(x: s * 0.68, y: -s * 0.12))
        ctx.strokePath()
        ctx.restoreGState()
    }
}
