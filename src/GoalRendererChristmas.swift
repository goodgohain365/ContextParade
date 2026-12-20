import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 01_christmas: 雪橇滑雪痕与溅雪（底层雪道滑痕 + 前景破雪卷浪/尾喷雪粉/鹿蹄飞雪）

    static func drawChristmasSnowUnderlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        tailPhase: CGFloat
    ) {
        let energy = max(0.35, min(1.0, swimEnergy))
        let flow = tailPhase * 0.72
        let runnerStart = x + w * 0.035
        let runnerEnd = x + w * 0.585
        let trackTrailLen: CGFloat = 18.0 + 24.0 * energy
        let xStart = max(4.0, runnerStart - trackTrailLen)
        let xEnd = x + w * 0.94
        let span = max(24.0, xEnd - xStart)
        let groundY = baseY - 0.5

        // 1. 贴地流动雪毯垫（底边淡冰蓝显形于浅底，上沿纯白雪雾显形于深底）
        let steps = 26
        let crestH: CGFloat = 2.8 + 1.5 * energy
        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: CGPoint(x: xStart, y: groundY))
        for i in 0...steps {
            let u = CGFloat(i) / CGFloat(steps)
            let px = xStart + span * u
            let env = sin(u * .pi)
            // 雪橇正下方略厚，向后渐变收薄
            let sleighWeight: CGFloat = (px >= runnerStart - 4.0 && px <= runnerEnd + 4.0) ? 1.0 : 0.72
            let drift = sin(u * .pi * 5.6 + flow) * (0.75 + 0.45 * energy)
                + cos(u * .pi * 9.2 + flow * 1.25) * 0.35
            let py = groundY + max(0.6, (crestH * sleighWeight + drift) * pow(env, 0.52))
            ctx.addLine(to: CGPoint(x: px, y: py))
        }
        ctx.addLine(to: CGPoint(x: xEnd, y: groundY))
        ctx.closePath()
        ctx.clip()

        let bedComps: [CGFloat] = [
            0.52, 0.78, 0.96, 0.48 + 0.14 * energy,
            0.84, 0.94, 1.00, 0.62 + 0.14 * energy,
            1.00, 1.00, 1.00, 0.12,
        ]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: bedComps, locations: [0.0, 0.55, 1.0], count: 3) {
            ctx.drawLinearGradient(
                g,
                start: CGPoint(x: xStart, y: groundY),
                end: CGPoint(x: xStart, y: groundY + crestH + 2.4),
                options: []
            )
        }
        ctx.restoreGState()

        // 2. 滑板拖出的双轨冰蓝+白雪压痕（向左侧平滑淡出，强化贴雪滑行感）
        let grooveStart = max(4.0, runnerStart - (16.0 + 22.0 * energy))
        let grooveEnd = runnerEnd - 2.0
        if grooveEnd - grooveStart > 10.0 {
            let grooves: [(CGFloat, CGFloat, CGFloat)] = [
                (groundY + 0.6, 1.45, 0.62),
                (groundY + 2.1, 1.05, 0.48),
            ]
            for (gy, lw, alphaBase) in grooves {
                ctx.saveGState()
                let path = CGMutablePath()
                path.move(to: CGPoint(x: grooveStart, y: gy))
                path.addQuadCurve(
                    to: CGPoint(x: grooveEnd, y: gy + 0.35),
                    control: CGPoint(x: (grooveStart + grooveEnd) * 0.5, y: gy - 0.55)
                )
                ctx.addPath(path)
                ctx.setLineWidth(lw + 0.75)
                ctx.setLineCap(.round)
                ctx.replacePathWithStrokedPath()
                ctx.clip()
                let gComps: [CGFloat] = [
                    0.50, 0.78, 0.96, 0.0,
                    0.56, 0.82, 0.98, alphaBase * (0.55 + 0.45 * energy),
                    0.96, 0.99, 1.00, alphaBase * 0.95,
                ]
                if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: gComps, locations: [0.0, 0.45, 1.0], count: 3) {
                    ctx.drawLinearGradient(
                        g,
                        start: CGPoint(x: grooveStart, y: gy),
                        end: CGPoint(x: grooveEnd, y: gy),
                        options: []
                    )
                }
                ctx.restoreGState()
            }
        }
    }

    static func drawChristmasSnowOverlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        tailPhase: CGFloat,
        phaseTime: CGFloat
    ) {
        let energy = max(0.35, min(1.0, swimEnergy))
        let flow = tailPhase * 0.88
        let groundY = baseY - 0.4
        let runnerStart = x + w * 0.035
        let runnerEnd = x + w * 0.585

        // 1. 滑板底缘轻覆薄雪雾与亮白雪脊（让木质滑板自然切入雪面，不悬空）
        let ridgeSteps = 18
        var ridgePts: [CGPoint] = []
        ridgePts.reserveCapacity(ridgeSteps + 1)
        let ridgeH: CGFloat = 2.0 + 1.05 * energy
        for i in 0...ridgeSteps {
            let u = CGFloat(i) / CGFloat(ridgeSteps)
            let px = runnerStart + (runnerEnd - runnerStart) * u
            let env = sin(u * .pi)
            let ripple = sin(u * .pi * 5.2 + flow) * (0.55 + 0.35 * energy)
            // 滑板前端翘角附近略堆起一小撮雪
            let bowLift: CGFloat = u > 0.78 ? ((u - 0.78) / 0.22) * (1.2 + 0.7 * energy) : 0.0
            let py = groundY + max(0.5, (ridgeH + ripple) * pow(env, 0.45) + bowLift)
            ridgePts.append(CGPoint(x: px, y: py))
        }

        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: CGPoint(x: runnerStart, y: groundY))
        for pt in ridgePts { ctx.addLine(to: pt) }
        ctx.addLine(to: CGPoint(x: runnerEnd, y: groundY))
        ctx.closePath()
        ctx.clip()
        let fgComps: [CGFloat] = [
            0.62, 0.85, 0.98, 0.46 + 0.14 * energy,
            0.92, 0.97, 1.00, 0.68 + 0.14 * energy,
            1.00, 1.00, 1.00, 0.22,
        ]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: fgComps, locations: [0.0, 0.58, 1.0], count: 3) {
            ctx.drawLinearGradient(
                g,
                start: CGPoint(x: runnerStart, y: groundY),
                end: CGPoint(x: runnerStart, y: groundY + ridgeH + 2.8),
                options: []
            )
        }
        ctx.restoreGState()

        // 冰蓝细底边 + 纯白顶脊，确保白底/深底双清晰
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.beginPath()
        for (idx, pt) in ridgePts.enumerated() {
            if idx == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
        }
        ctx.setStrokeColor(NSColor.fromHex("#74BCE8", alpha: 0.48 + 0.18 * energy).cgColor)
        ctx.setLineWidth(1.8)
        ctx.strokePath()
        ctx.beginPath()
        for (idx, pt) in ridgePts.enumerated() {
            let p2 = CGPoint(x: pt.x, y: pt.y + 0.25)
            if idx == 0 { ctx.move(to: p2) } else { ctx.addLine(to: p2) }
        }
        ctx.setStrokeColor(NSColor(calibratedWhite: 1.0, alpha: 0.86).cgColor)
        ctx.setLineWidth(1.05)
        ctx.strokePath()
        ctx.restoreGState()

        // 2. 滑板前端翘角破雪卷浪（约 0.575w 处向前上方推起一簇蓬松雪花卷）
        let plowX = x + w * 0.575
        let plowY = groundY + 2.2
        let plowPulse = 0.5 + 0.5 * sin(flow * 1.15)
        ctx.saveGState()
        ctx.setLineCap(.round)
        let curlPath = CGMutablePath()
        curlPath.move(to: CGPoint(x: plowX - 2.6, y: plowY - 0.6))
        curlPath.addQuadCurve(
            to: CGPoint(x: plowX + 2.2 + 1.4 * energy, y: plowY + 2.4 + 1.4 * energy + 0.6 * plowPulse),
            control: CGPoint(x: plowX + 2.8 + 0.8 * energy, y: plowY + 0.3)
        )
        ctx.addPath(curlPath)
        ctx.setStrokeColor(NSColor.fromHex("#6CB7E6", alpha: 0.55 + 0.20 * energy).cgColor)
        ctx.setLineWidth(2.1)
        ctx.strokePath()
        ctx.addPath(curlPath)
        ctx.setStrokeColor(NSColor(calibratedWhite: 1.0, alpha: 0.90).cgColor)
        ctx.setLineWidth(1.25)
        ctx.strokePath()
        ctx.restoreGState()

        // 3. 滑板尾部向后上方持续喷溅的碎雪粉、雪团与细小六角雪晶
        let sprayCount = 10
        let sprayBaseX = x + w * 0.065
        for i in 0..<sprayCount {
            let seed = CGFloat(i)
            let cycle = (tailPhase * 0.23 + seed / CGFloat(sprayCount)).truncatingRemainder(dividingBy: 1.0)
            let t = cycle < 0 ? cycle + 1.0 : cycle
            let spreadVx: CGFloat = (13.0 + CGFloat((i * 7) % 11) * 1.45) * (0.58 + 0.55 * energy)
            let spreadVy: CGFloat = (7.2 + CGFloat((i * 5) % 7) * 1.25) * (0.55 + 0.55 * energy)
            let px = sprayBaseX + CGFloat((i % 3) - 1) * 2.2 - spreadVx * t
            if px < 3.0 { continue }
            let py = groundY + 1.4 + spreadVy * t - 8.2 * t * t
            let fade = t < 0.14 ? (t / 0.14) : max(0.0, 1.0 - (t - 0.14) / 0.86)
            let alpha = fade * (0.58 + 0.36 * energy)
            if alpha < 0.05 { continue }

            if i % 4 == 0 {
                // 偶尔扬起的细小晶莹雪花
                drawSnowSpeckHalo(ctx: ctx, cx: px, cy: py, r: 1.85 * fade + 0.7, alpha: alpha * 0.55)
                drawMiniSnowflake(ctx: ctx, cx: px, cy: py, r: 1.8 + 1.0 * fade, angle: phaseTime * 2.2 + seed, alpha: alpha)
            } else {
                // 冰蓝微晕 + 纯白碎雪粉团
                let r = (1.15 + CGFloat(i % 3) * 0.38) * (0.45 + 0.55 * fade) * (0.75 + 0.30 * energy)
                drawSnowSpeckHalo(ctx: ctx, cx: px, cy: py, r: r, alpha: alpha)
            }
        }

        // 4. 驯鹿前后蹄交替蹬地踢起的轻快飞雪点（hind ~0.635w, front ~0.925w）
        let hoofSpecs: [(CGFloat, CGFloat)] = [
            (0.635, 0.00),
            (0.925, 0.50),
        ]
        for (hIdx, (hxFrac, phaseOff)) in hoofSpecs.enumerated() {
            let hx = x + w * hxFrac
            let hy = groundY + 1.2
            for k in 0..<3 {
                let raw = (tailPhase * 0.26 + phaseOff + CGFloat(k) * 0.16).truncatingRemainder(dividingBy: 1.0)
                let t = raw < 0 ? raw + 1.0 : raw
                let vx: CGFloat = (7.0 + CGFloat(k) * 3.0) * (0.60 + 0.48 * energy)
                let vy: CGFloat = (5.8 + CGFloat((k + hIdx) % 3) * 1.6) * (0.55 + 0.55 * energy)
                let px = hx - vx * t
                let py = hy + vy * t - 7.8 * t * t
                let fade = t < 0.15 ? (t / 0.15) : max(0.0, 1.0 - (t - 0.15) / 0.85)
                let alpha = fade * (0.50 + 0.40 * energy)
                if alpha > 0.05 {
                    let r = (0.95 + 0.45 * fade) * (0.75 + 0.25 * energy)
                    drawSnowSpeckHalo(ctx: ctx, cx: px, cy: py, r: r, alpha: alpha)
                }
            }
        }
    }

    private static func drawSnowSpeckHalo(ctx: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, alpha: CGFloat) {
        ctx.saveGState()
        // 外圈淡冰蓝描晕（浅底不隐身）+ 内核纯白雪粉（深底晶莹发亮）
        let outerR = r + 0.75
        ctx.setFillColor(NSColor.fromHex("#70BAE8", alpha: alpha * 0.44).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - outerR, y: cy - outerR, width: outerR * 2, height: outerR * 2))
        ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: min(1.0, alpha * 0.96)).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        ctx.restoreGState()
    }

    // MARK: - 01_christmas: 星尘拖尾

    static func drawStardustTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(84.0, max(14.0, sleighLeft - trackX0 + 14.0))
        let count = 11
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 2.2).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 8.0 - frac * trailLen
            if sx < trackX0 { continue }
            let wave = sin(phaseTime * 4.5 + CGFloat(k) * 1.15) * 5.6
            let sy = baseY + 10.5 + wave * (0.45 + 0.55 * frac)
            let fade = max(0.0, 1.0 - frac)
            let col = trailColors.isEmpty ? NSColor.yellow : trailColors[k % trailColors.count]
            let r = 1.0 + 2.0 * fade
            ctx.saveGState()
            ctx.setFillColor(col.withAlphaComponent(0.85 * fade).cgColor)
            if k % 2 == 0 {
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: r * 1.3)
            } else {
                ctx.fillEllipse(in: CGRect(x: sx - r * 0.55, y: sy - r * 0.55, width: r * 1.1, height: r * 1.1))
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 01_christmas: 终点圣诞树（树身彩灯串一闪一闪 + 三态光晕 + 满格欢快脉动）

    static func drawChristmasTree(
        ctx: CGContext,
        centerX: CGFloat,
        baseY: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        let treeX = centerX - 2.5
        let bounceScale: CGFloat = level == .red ? (1.0 + 0.048 * abs(sin(phaseTime * 7.6))) : 1.0
        let treeScale: CGFloat = 0.86 * bounceScale

        ctx.saveGState()

        // 1. 树身背后整体三态暖金光晕（与聚宝盆/樱花树对齐发光气场）
        let bodyHaloY = baseY + 26.0
        let bodyHaloR: CGFloat = level == .red ? (31.0 + 5.0 * sin(phaseTime * 8.2))
            : (level == .yellow ? (24.0 + 3.2 * sin(phaseTime * 4.6)) : 18.5)
        let bodyHaloAlpha: CGFloat = level == .red ? 0.68 : (level == .yellow ? 0.48 : 0.30)
        let bodyHaloComps: [CGFloat] = level == .red
            ? [1.0, 0.86, 0.34, bodyHaloAlpha, 1.0, 0.32, 0.24, 0.0]
            : (level == .yellow
                ? [1.0, 0.88, 0.32, bodyHaloAlpha, 1.0, 0.68, 0.16, 0.0]
                : [1.0, 0.90, 0.48, bodyHaloAlpha, 0.35, 0.85, 0.52, 0.0])
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: bodyHaloComps, locations: [0, 1], count: 2) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: treeX, y: bodyHaloY),
                startRadius: 2.0,
                endCenter: CGPoint(x: treeX, y: bodyHaloY),
                endRadius: bodyHaloR,
                options: []
            )
        }

        ctx.translateBy(x: treeX, y: baseY)
        ctx.scaleBy(x: treeScale, y: treeScale)
        ctx.translateBy(x: -treeX, y: -baseY)

        let starY = baseY + 55.0

        // 2. 树顶星星独立发光晕
        let starHaloR: CGFloat = level == .red ? (20.0 + 5.0 * sin(phaseTime * 8.5))
            : (level == .yellow ? (14.5 + 3.0 * sin(phaseTime * 4.8)) : (11.5 + 1.8 * sin(phaseTime * 3.0)))
        let starHaloAlpha: CGFloat = level == .red ? 0.82 : (level == .yellow ? 0.58 : 0.42)
        let starHaloColor: [CGFloat] = level == .red
            ? [1.0, 0.96, 0.62, starHaloAlpha, 1.0, 0.40, 0.22, 0.0]
            : [1.0, 0.92, 0.44, starHaloAlpha, 1.0, 0.82, 0.25, 0.0]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: starHaloColor, locations: [0, 1], count: 2) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: treeX, y: starY),
                startRadius: 1.0,
                endCenter: CGPoint(x: treeX, y: starY),
                endRadius: starHaloR,
                options: []
            )
        }

        // 3. 树干
        let trunkRect = CGRect(x: treeX - 3.2, y: baseY, width: 6.4, height: 9.0)
        let trunkPath = NSBezierPath(roundedRect: trunkRect, xRadius: 1.5, yRadius: 1.5)
        NSColor(calibratedRed: 0.54, green: 0.32, blue: 0.18, alpha: 1).setFill()
        trunkPath.fill()
        NSColor(calibratedRed: 0.28, green: 0.16, blue: 0.08, alpha: 1).setStroke()
        trunkPath.lineWidth = 0.9
        trunkPath.stroke()

        // 4. 三层翠绿雪松树冠
        let tiers: [(CGFloat, CGFloat, CGFloat, NSColor)] = [
            (baseY + 7.5,  baseY + 28.0, 19.0, NSColor(calibratedRed: 0.09, green: 0.50, blue: 0.27, alpha: 1)),
            (baseY + 21.0, baseY + 40.5, 15.5, NSColor(calibratedRed: 0.12, green: 0.59, blue: 0.32, alpha: 1)),
            (baseY + 33.5, baseY + 52.0, 11.2, NSColor(calibratedRed: 0.16, green: 0.68, blue: 0.37, alpha: 1)),
        ]
        for (yb, yt, hw, col) in tiers {
            let tri = NSBezierPath()
            tri.move(to: CGPoint(x: treeX, y: yt))
            tri.line(to: CGPoint(x: treeX + hw, y: yb))
            tri.line(to: CGPoint(x: treeX - hw, y: yb))
            tri.close()
            col.setFill()
            tri.fill()
            NSColor(calibratedRed: 0.05, green: 0.28, blue: 0.16, alpha: 1).setStroke()
            tri.lineWidth = 0.9
            tri.stroke()

            let snow = NSBezierPath()
            snow.move(to: CGPoint(x: treeX, y: yt - 1.5))
            snow.line(to: CGPoint(x: treeX - hw * 0.72, y: yb + 2.5))
            NSColor(calibratedRed: 0.88, green: 0.98, blue: 0.95, alpha: 0.72).setStroke()
            snow.lineWidth = 1.1
            snow.stroke()
        }

        // 5. 树身缠绕的细彩灯串丝带
        let garlands: [(CGPoint, CGPoint, CGPoint)] = [
            (CGPoint(x: treeX - 13.0, y: baseY + 13.5), CGPoint(x: treeX + 12.0, y: baseY + 17.0), CGPoint(x: treeX - 0.5, y: baseY + 10.8)),
            (CGPoint(x: treeX - 10.5, y: baseY + 26.0), CGPoint(x: treeX + 9.5,  y: baseY + 29.8), CGPoint(x: treeX - 0.5, y: baseY + 23.6)),
            (CGPoint(x: treeX - 6.8,  y: baseY + 38.0), CGPoint(x: treeX + 6.2,  y: baseY + 41.2), CGPoint(x: treeX - 0.3, y: baseY + 36.2)),
        ]
        ctx.saveGState()
        ctx.setStrokeColor(NSColor.fromHex("#FFE89A", alpha: level == .red ? 0.55 : 0.34).cgColor)
        ctx.setLineWidth(0.75)
        for (p0, p1, ctrl) in garlands {
            ctx.beginPath()
            ctx.move(to: p0)
            ctx.addQuadCurve(to: p1, control: ctrl)
            ctx.strokePath()
        }
        ctx.restoreGState()

        // 6. 11 颗高对比度一闪一闪彩灯（暗态灯珠 + 亮态彩色外光晕 + 白亮灯芯 + 四芒星闪光）
        let lights: [(CGFloat, CGFloat, NSColor, CGFloat)] = [
            (-11.2, 13.4, NSColor.fromHex("#FF3B4E"), 0.0),
            ( -4.2, 12.2, NSColor.fromHex("#FFD644"), 1.3),
            (  3.4, 13.2, NSColor.fromHex("#4DD0FF"), 2.6),
            ( 10.4, 16.0, NSColor.fromHex("#FF7EB6"), 3.9),
            ( -8.6, 25.6, NSColor.fromHex("#5CF29B"), 0.8),
            ( -1.8, 24.8, NSColor.fromHex("#FF3B4E"), 2.1),
            (  5.2, 26.8, NSColor.fromHex("#FFD644"), 3.4),
            (  8.6, 29.2, NSColor.fromHex("#4DD0FF"), 4.7),
            ( -5.2, 37.8, NSColor.fromHex("#FF7EB6"), 1.6),
            (  0.4, 37.2, NSColor.fromHex("#FFF3A6"), 3.0),
            (  4.8, 40.4, NSColor.fromHex("#FF3B4E"), 4.4),
        ]
        let blinkSpeed: CGFloat = level == .red ? 10.8 : (level == .yellow ? 6.2 : 3.8)
        for (idx, (ox, oy, baseCol, ph)) in lights.enumerated() {
            // 高对比度闪烁波形：明显暗下去再骤然点亮，呈现真实圣诞串灯一闪一闪效果
            let wave: CGFloat
            if level == .red {
                // 满格 100%：红金彩虹高速跑马灯齐闪
                let chase = sin(phaseTime * blinkSpeed - CGFloat(idx) * 0.72)
                wave = pow(0.5 + 0.5 * chase, 1.8)
            } else {
                let s = sin(phaseTime * blinkSpeed + ph)
                wave = pow(0.5 + 0.5 * s, 2.5)
            }
            let lx = treeX + ox
            let ly = baseY + oy
            let col = level == .yellow && idx % 3 == 0 ? NSColor.fromHex("#FFD60A") : baseCol

            // 亮起时的柔和彩色发光晕
            if wave > 0.18 {
                let glowR = (3.4 + 3.2 * wave) * (level == .red ? 1.25 : 1.0)
                let ga = (0.52 + 0.36 * wave) * (level == .red ? 1.0 : 0.88)
                if let rgb = col.usingColorSpace(.deviceRGB) {
                    let comps: [CGFloat] = [
                        rgb.redComponent, rgb.greenComponent, rgb.blueComponent, ga,
                        rgb.redComponent, rgb.greenComponent, rgb.blueComponent, 0.0,
                    ]
                    if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: comps, locations: [0, 1], count: 2) {
                        ctx.drawRadialGradient(
                            g,
                            startCenter: CGPoint(x: lx, y: ly),
                            startRadius: 0.3,
                            endCenter: CGPoint(x: lx, y: ly),
                            endRadius: glowR,
                            options: []
                        )
                    }
                }
            }

            // 彩灯本体（暗态偏小偏暗，亮态饱满明亮）
            let bulbR = (1.45 + 1.05 * wave) * (level == .red ? 1.12 : 1.0)
            let bulbAlpha = 0.28 + 0.72 * wave
            ctx.setFillColor(col.withAlphaComponent(bulbAlpha).cgColor)
            ctx.fillEllipse(in: CGRect(x: lx - bulbR, y: ly - bulbR, width: bulbR * 2, height: bulbR * 2))

            // 亮态灯芯纯白高光 + 峰值四芒星闪烁
            if wave > 0.45 {
                let coreR = bulbR * (0.45 + 0.22 * wave)
                ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: 0.92 * wave).cgColor)
                ctx.fillEllipse(in: CGRect(x: lx - coreR, y: ly - coreR, width: coreR * 2, height: coreR * 2))
            }
            if wave > 0.72 {
                let spark = (wave - 0.72) / 0.28
                let sr = (2.2 + 2.4 * spark) * (level == .red ? 1.22 : 1.0)
                ctx.saveGState()
                ctx.setFillColor(NSColor.fromHex("#FFFCE8", alpha: 0.95 * spark).cgColor)
                drawStar4(ctx: ctx, cx: lx, cy: ly, r: sr)
                ctx.restoreGState()
            }
        }

        // 7. 树顶大金星（随节奏呼吸闪烁 + 十字星芒）
        let starPulse = 0.5 + 0.5 * sin(phaseTime * (level == .red ? 9.5 : 4.2))
        let sr: CGFloat = level == .red ? (7.4 + 1.5 * starPulse) : (6.0 + 0.7 * starPulse)
        drawStar5(
            ctx: ctx,
            cx: treeX,
            cy: starY,
            rOuter: sr,
            rInner: sr * 0.44,
            color: NSColor(calibratedRed: 1.0, green: 0.90, blue: 0.36, alpha: 1.0)
        )
        ctx.saveGState()
        ctx.setFillColor(NSColor.fromHex("#FFFDF0", alpha: 0.72 + 0.28 * starPulse).cgColor)
        drawStar4(ctx: ctx, cx: treeX, cy: starY, r: sr * (0.72 + 0.42 * starPulse))
        ctx.restoreGState()

        ctx.restoreGState()

        // 8. 树梢轻柔常驻微飘雪（绿/黄态轻盈点缀，红态由大特效接管漫天飘雪）
        if level != .red {
            let snowCount = level == .yellow ? 5 : 3
            let snowDur: CGFloat = 2.8
            for i in 0..<snowCount {
                let t = ((phaseTime + CGFloat(i) * (snowDur / CGFloat(snowCount)))
                    .truncatingRemainder(dividingBy: snowDur)) / snowDur
                let sx = treeX + (CGFloat(i % 3) - 1.0) * 13.0 + sin(t * 5.2 + CGFloat(i) * 1.9) * 3.8
                let sy = baseY + 52.0 - t * 44.0
                let fade = t < 0.18 ? (t / 0.18) : (t > 0.75 ? max(0.0, (1.0 - t) / 0.25) : 1.0)
                ctx.saveGState()
                ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: 0.85 * fade).cgColor)
                let r: CGFloat = (i % 2 == 0) ? 1.35 : 1.05
                ctx.fillEllipse(in: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2))
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 01_christmas: 100% 圣诞狂欢大特效（金光爆发环 + 5 朵大烟花 + 礼盒喷泉 + 漫天飘雪金星雨）

    static func drawChristmasFireworksAndGifts(
        ctx: CGContext,
        treeX: CGFloat,
        sleighX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        let tx = treeX - 2.5
        let starCenterY = baseY + 48.0

        // 1. 树顶周期性金色光波爆发环 + 8 道旋转星芒射线
        let ringDur: CGFloat = 1.25
        for waveIdx in 0..<2 {
            let raw = celebrationTime - CGFloat(waveIdx) * (ringDur * 0.5)
            if raw < 0 { continue }
            let lt = raw.truncatingRemainder(dividingBy: ringDur) / ringDur
            let ease = 1.0 - pow(1.0 - lt, 2.5)
            let ringR = 5.0 + ease * 32.0
            let ringAlpha = max(0.0, (1.0 - lt) * 0.78)
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(waveIdx == 0 ? "#FFE46B" : "#FF7B7B", alpha: ringAlpha).cgColor)
            ctx.setLineWidth(2.2 * (1.0 - lt) + 0.6)
            ctx.strokeEllipse(in: CGRect(x: tx - ringR, y: starCenterY - ringR, width: ringR * 2, height: ringR * 2))
            ctx.restoreGState()
        }

        ctx.saveGState()
        let raySpin = phaseTime * 1.35
        let rayPulse = 0.65 + 0.35 * sin(phaseTime * 7.5)
        for k in 0..<8 {
            let ang = raySpin + CGFloat(k) * (.pi / 4.0)
            let len: CGFloat = (k % 2 == 0 ? 22.0 : 15.0) * rayPulse
            ctx.setStrokeColor(NSColor.fromHex("#FFF3A6", alpha: 0.62 * rayPulse).cgColor)
            ctx.setLineWidth(k % 2 == 0 ? 1.5 : 1.0)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: tx + cos(ang) * 5.0, y: starCenterY + sin(ang) * 5.0))
            ctx.addLine(to: CGPoint(x: tx + cos(ang) * len, y: starCenterY + sin(ang) * len))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // 2. 5 朵大型圣诞彩焰烟花（错峰横向铺开 155pt，覆盖圣诞树与雪橇上方整片天空）
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (tx - 6.0,   baseY + 46.0, 0.00, 27.0, [NSColor.fromHex("#FF4D5A"), NSColor.fromHex("#FFE05C"), NSColor.fromHex("#FFFBE0")]),
            (tx - 46.0,  baseY + 48.0, 0.16, 26.0, [NSColor.fromHex("#52F2A5"), NSColor.fromHex("#FFE466"), NSColor.fromHex("#FF7EB6")]),
            (tx - 88.0,  baseY + 44.0, 0.32, 24.0, [NSColor.fromHex("#66D9FF"), NSColor.fromHex("#FFD152"), NSColor.fromHex("#FFFFFF")]),
            (tx - 128.0, baseY + 46.0, 0.48, 23.0, [NSColor.fromHex("#FF75B5"), NSColor.fromHex("#FFE270"), NSColor.fromHex("#70F5B8")]),
            (tx - 28.0,  baseY + 38.0, 0.66, 22.0, [NSColor.fromHex("#FFD94A"), NSColor.fromHex("#FF5252"), NSColor.fromHex("#FFF6C4")]),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.55)

        // 3. 9 个彩带礼盒双向喷泉（雪橇麻袋抛洒 + 圣诞树四周欢快蹦出）
        let gifts: [(Bool, CGFloat, CGFloat, CGFloat, NSColor, NSColor, CGFloat, CGFloat)] = [
            (true,  -58, 48, -195, NSColor.fromHex("#E83A48"), NSColor.fromHex("#FFDA58"), 0.00, 8.2),
            (true,  -26, 56,  165, NSColor.fromHex("#2EB26C"), NSColor.fromHex("#FF5E5E"), 0.10, 7.6),
            (true,    8, 52, -155, NSColor.fromHex("#F8BA34"), NSColor.fromHex("#E43846"), 0.20, 8.0),
            (true,   32, 44,  180, NSColor.fromHex("#8E6CFF"), NSColor.fromHex("#FFE066"), 0.34, 7.2),
            (false, -38, 50,  175, NSColor.fromHex("#48A6F5"), NSColor.fromHex("#FFE066"), 0.06, 8.0),
            (false, -14, 56, -165, NSColor.fromHex("#E24E94"), NSColor.fromHex("#FFEB82"), 0.18, 7.8),
            (false,  12, 46,  150, NSColor.fromHex("#E83A48"), NSColor.fromHex("#FFFFFF"), 0.28, 7.4),
            (false, -52, 42, -180, NSColor.fromHex("#36C987"), NSColor.fromHex("#FFD952"), 0.42, 7.2),
            (false,  -4, 48,  190, NSColor.fromHex("#FF8F38"), NSColor.fromHex("#FFF4A3"), 0.54, 7.5),
        ]
        let loopDur: CGFloat = 1.60
        for (fromSack, vx, vy, rspd, bcol, rcol, dt0, sz) in gifts {
            let raw = celebrationTime - dt0 * loopDur
            if raw < 0 { continue }
            let lt = raw.truncatingRemainder(dividingBy: loopDur) / loopDur
            let ox = fromSack ? sleighX : tx
            let oy = fromSack ? (baseY + 23.0) : (baseY + 26.0)
            let gx = ox + vx * 0.80 * lt
            let gy = oy + (vy * 0.74 * lt - 38.0 * lt * lt)
            let fade = lt < 0.62 ? 1.0 : max(0.0, (1.0 - lt) / 0.38)
            drawGiftBox(ctx: ctx, cx: gx, cy: gy, size: sz, angleDeg: rspd * lt, boxCol: bcol, ribbonCol: rcol, alpha: fade)
        }

        // 4. 漫天闪亮圣诞雪花 & 金色星尘雨（跨越 180pt 宽幅天空）
        let snowSpan = max(175.0, (tx - sleighX) + 120.0)
        let snowDur: CGFloat = 2.15
        for i in 0..<22 {
            let phaseOff = CGFloat(i) * 0.113
            let t = ((celebrationTime + phaseOff).truncatingRemainder(dividingBy: snowDur)) / snowDur
            let seedX = CGFloat((i * 47 + 13) % 100) / 100.0
            let startX = tx + 16.0 - seedX * snowSpan
            let px = startX - 24.0 * t + sin(t * 6.8 + CGFloat(i) * 1.5) * 6.0
            let py = baseY + 68.0 - t * 65.0
            let fade = t < 0.12 ? (t / 0.12) : (t > 0.76 ? max(0.0, (1.0 - t) / 0.24) : 1.0)
            let twinkle = 0.55 + 0.45 * sin(phaseTime * 9.0 + CGFloat(i) * 1.7)

            if i % 3 == 0 {
                // 闪烁暖金四芒星尘
                ctx.saveGState()
                ctx.setFillColor(NSColor.fromHex("#FFE57F", alpha: 0.95 * fade * twinkle).cgColor)
                drawStar4(ctx: ctx, cx: px, cy: py, r: 2.2 + 1.6 * twinkle)
                ctx.restoreGState()
            } else if i % 3 == 1 {
                // 精致六角小雪花
                drawMiniSnowflake(ctx: ctx, cx: px, cy: py, r: 2.6 + CGFloat(i % 2) * 0.8, angle: phaseTime * 1.6 + CGFloat(i), alpha: 0.92 * fade)
            } else {
                // 柔亮雪点
                let r: CGFloat = 1.4 + CGFloat(i % 2) * 0.5
                ctx.saveGState()
                ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: 0.88 * fade).cgColor)
                ctx.fillEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2))
                ctx.restoreGState()
            }
        }
    }

    private static func drawMiniSnowflake(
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
        ctx.setStrokeColor(NSColor(calibratedRed: 0.93, green: 0.98, blue: 1.0, alpha: alpha).cgColor)
        ctx.setLineWidth(0.75)
        ctx.setLineCap(.round)
        for k in 0..<3 {
            let a = CGFloat(k) * (.pi / 3.0)
            let dx = cos(a) * r
            let dy = sin(a) * r
            ctx.beginPath()
            ctx.move(to: CGPoint(x: -dx, y: -dy))
            ctx.addLine(to: CGPoint(x: dx, y: dy))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }
}
