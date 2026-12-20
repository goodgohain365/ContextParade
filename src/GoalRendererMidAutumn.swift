import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 06_mid_autumn: 玉兔踏祥云脚下流动云雾与月华光带

    static func drawMidAutumnCloudUnderlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        phaseTime: CGFloat
    ) {
        // 1. 祥云底柔和月华紫金浮云光晕（贴合星夜紫->桂花金进度条色调）
        let cloudCenterX = x + w * 0.50
        let cloudCenterY = baseY + 4.8
        ctx.saveGState()
        let glowComps: [CGFloat] = [
            0.78, 0.68, 1.00, 0.28 + 0.14 * swimEnergy,
            1.00, 0.86, 0.48, 0.0,
        ]
        if let g = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: glowComps,
            locations: [0, 1],
            count: 2
        ) {
            ctx.translateBy(x: cloudCenterX, y: cloudCenterY)
            ctx.scaleBy(x: 1.65, y: 0.42)
            ctx.drawRadialGradient(
                g,
                startCenter: .zero,
                startRadius: 1.0,
                endCenter: .zero,
                endRadius: w * 0.34,
                options: []
            )
        }
        ctx.restoreGState()

        // 2. 两缕向后轻掠的淡紫月白流云气丝（随奔跃速度增强）
        for idx in 0..<2 {
            let p = (phaseTime * (1.85 + 1.15 * swimEnergy) + CGFloat(idx) * 0.52)
                .truncatingRemainder(dividingBy: 1.0)
            let alpha = sin(p * .pi) * (0.34 + 0.28 * swimEnergy)
            if alpha < 0.04 { continue }
            let startX = x + w * (idx == 0 ? 0.32 : 0.68) - p * (10.0 + 6.0 * swimEnergy)
            let len: CGFloat = 9.0 + 5.5 * swimEnergy
            let wy = baseY + (idx == 0 ? 2.4 : 4.2) + sin(phaseTime * 4.5 + CGFloat(idx) * 2.1) * 0.8

            ctx.saveGState()
            let colHex = idx == 0 ? "#D8CCFF" : "#FFE89E"
            ctx.setStrokeColor(NSColor.fromHex(colHex, alpha: alpha).cgColor)
            ctx.setLineWidth(idx == 0 ? 1.35 : 1.05)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: startX, y: wy))
            ctx.addQuadCurve(
                to: CGPoint(x: startX - len, y: wy - 0.5),
                control: CGPoint(x: startX - len * 0.5, y: wy + 1.8)
            )
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    static func drawMidAutumnCloudOverlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        phaseTime: CGFloat
    ) {
        // 祥云尾梢轻逸的 3 团微型祥云雾泡 + 月桂金星点
        for i in 0..<3 {
            let t = (phaseTime * (1.55 + 0.95 * swimEnergy) + CGFloat(i) * 0.33)
                .truncatingRemainder(dividingBy: 1.0)
            let fade = sin(t * .pi)
            if fade < 0.06 { continue }
            let px = x + w * (0.14 + CGFloat(i) * 0.06) - t * (12.0 + 7.0 * swimEnergy)
            let py = baseY + 3.2 + CGFloat(i % 2) * 3.0 + sin(t * 4.8 + CGFloat(i)) * 1.4
            let r = (2.1 - 0.8 * t) * (0.85 + 0.25 * swimEnergy)

            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex(i == 1 ? "#FFF6D6" : "#EAE2FF", alpha: 0.42 * fade).cgColor)
            ctx.fillEllipse(in: CGRect(x: px - r * 1.35, y: py - r * 0.85, width: r * 2.7, height: r * 1.7))
            if i == 1 {
                ctx.setFillColor(NSColor.fromHex("#FFD54F", alpha: 0.82 * fade).cgColor)
                drawStar4(ctx: ctx, cx: px + 2.2, cy: py + 4.8, r: 1.5 * fade + 0.5)
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 06_mid_autumn: 桂花瓣与暖金月华星尘拖尾

    static func drawOsmanthusMoonTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(108.0, max(18.0, sleighLeft - trackX0 + 16.0))

        // 1. 两缕月桂金与星月紫轻盈丝带风线（呼应玉兔飘扬的月桂金飘带）
        for wIdx in 0..<2 {
            let phase = (phaseTime * 2.05 + CGFloat(wIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let wxEnd = sleighLeft + 8.0 - phase * min(48.0, trailLen * 0.56)
            let wxStart = max(trackX0, wxEnd - 18.0)
            if wxEnd - wxStart > 4.0 {
                let wy = baseY + (wIdx == 0 ? 17.0 : 9.2) + sin(phaseTime * 4.4 + CGFloat(wIdx) * 2.2) * 1.7
                let wAlpha = sin(phase * .pi) * 0.44
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex(wIdx == 0 ? "#FFD54F" : "#CEB5FF", alpha: wAlpha).cgColor)
                ctx.setLineWidth(wIdx == 0 ? 1.15 : 0.95)
                ctx.setLineCap(.round)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: wxStart, y: wy))
                ctx.addQuadCurve(
                    to: CGPoint(x: wxEnd, y: wy + 1.0),
                    control: CGPoint(x: (wxStart + wxEnd) * 0.5, y: wy + (wIdx == 0 ? 3.0 : -2.2))
                )
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 2. 14 枚四瓣金桂花与月华星尘混合拖尾
        let palette: [NSColor] = trailColors.isEmpty
            ? [
                NSColor.fromHex("#FFD54F"),
                NSColor.fromHex("#FFB300"),
                NSColor.fromHex("#FFF3B0"),
                NSColor.fromHex("#CEB5FF"),
            ]
            : trailColors
        let count = 14
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 1.9).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 8.0 - frac * trailLen
            if sx < trackX0 { continue }
            let wave = sin(phaseTime * 3.6 + CGFloat(k) * 1.35) * 6.0
            let driftY = 13.2 + 6.3 * sin(CGFloat(k) * 2.1) + wave * (0.42 + 0.58 * frac)
            let sy = max(baseY + 3.6, baseY + driftY)
            let fade = max(0.0, 1.0 - frac)
            let alpha = 0.94 * fade
            let col = palette[k % palette.count]
            let angle = phaseTime * (k % 2 == 0 ? 2.1 : -1.9) + CGFloat(k) * 0.95

            if k % 3 == 0 {
                // 灵动月华四芒星
                ctx.saveGState()
                ctx.setFillColor(col.withAlphaComponent(alpha).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: 1.7 + 1.6 * fade)
                ctx.restoreGState()
            } else {
                // 清晰四瓣小金桂花（带温润琥珀细边，深浅底俱清）
                let flowerR = 2.4 + 1.45 * fade
                drawOsmanthusFlower(ctx: ctx, cx: sx, cy: sy, r: flowerR, angle: angle, color: col, alpha: alpha)
            }
        }
    }

    // MARK: - 06_mid_autumn: 云端满月桂花终点（三态月华清辉 + 金桂飘落 + 星光闪烁）

    static func drawMidAutumnMoonGoal(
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
            return 1.14
        }()
        let w = min(68.0, h * aspect)
        let drawH = w / aspect
        let moonX = centerX - 13.5
        let moonBaseY = baseY - 2.0
        let glowCenterY = moonBaseY + drawH * 0.54

        ctx.saveGState()

        // 1. 三态云端满月光晕（绿灯温润清辉 / 黄灯暖金呼吸 / 红灯满月大放异彩）
        let haloR: CGFloat = level == .red ? (38.5 + 5.0 * sin(phaseTime * 6.8))
            : (level == .yellow ? (32.5 + 3.2 * sin(phaseTime * 4.0)) : (27.0 + 1.6 * sin(phaseTime * 2.2)))
        let haloAlpha: CGFloat = level == .red ? 0.72 : (level == .yellow ? 0.54 : 0.38)
        let haloComps: [CGFloat] = level == .red
            ? [1.00, 0.94, 0.62, haloAlpha, 0.70, 0.54, 1.00, 0.0]
            : (level == .yellow
                ? [1.00, 0.88, 0.45, haloAlpha, 0.85, 0.65, 0.98, 0.0]
                : [1.00, 0.92, 0.64, haloAlpha, 0.62, 0.52, 0.95, 0.0])
        if let g = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: haloComps,
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: moonX, y: glowCenterY),
                startRadius: 3.0,
                endCenter: CGPoint(x: moonX, y: glowCenterY),
                endRadius: haloR,
                options: []
            )
        }

        // 黄/红灯时叠加一圈柔和外月晕环，呈现“云端月轮渐盈 -> 满月清辉”
        if level != .green {
            let ringPulse = (phaseTime * (level == .red ? 1.45 : 0.85)).truncatingRemainder(dividingBy: 1.0)
            let ringR = drawH * 0.42 + ringPulse * (level == .red ? 16.0 : 9.0)
            let ringAlpha = (1.0 - ringPulse) * (level == .red ? 0.62 : 0.36)
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex("#FFE082", alpha: ringAlpha).cgColor)
            ctx.setLineWidth(level == .red ? 1.5 : 1.0)
            ctx.strokeEllipse(in: CGRect(x: moonX - ringR, y: glowCenterY - ringR, width: ringR * 2, height: ringR * 2))
            ctx.restoreGState()
        }

        // 2. 满月桂花主体贴图（云端轻微悬浮漂浮感，红灯欢快脉动）
        let floatY: CGFloat = sin(phaseTime * 2.4) * (level == .red ? 1.8 : 0.95)
        let pulseScale: CGFloat = level == .red ? (1.0 + 0.042 * abs(sin(phaseTime * 6.4))) : 1.0
        ctx.saveGState()
        ctx.translateBy(x: moonX, y: moonBaseY + floatY)
        ctx.scaleBy(x: pulseScale, y: pulseScale)
        if let cg = goalSprite {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: 0, width: w, height: drawH))
        } else {
            drawFallbackMoon(ctx: ctx, w: w, h: drawH)
        }
        ctx.restoreGState()

        // 3. 月轮与桂花枝周边常驻闪烁星辉（4 颗温润星点）
        let glints: [(CGFloat, CGFloat, CGFloat, String)] = [
            (-w * 0.36, drawH * 0.84, 0.0, "#FFF8DC"),
            ( w * 0.34, drawH * 0.88, 1.7, "#FFD54F"),
            ( w * 0.38, drawH * 0.46, 3.3, "#FFE082"),
            (-w * 0.42, drawH * 0.32, 4.9, "#CEB5FF"),
        ]
        let glintSpeed: CGFloat = level == .red ? 7.2 : (level == .yellow ? 4.4 : 2.6)
        for (gx, gy, ph, hex) in glints {
            let p = max(0.0, sin(phaseTime * glintSpeed + ph))
            if p < 0.22 { continue }
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex(hex, alpha: 0.90 * p).cgColor)
            drawStar4(ctx: ctx, cx: moonX + gx, cy: moonBaseY + floatY + gy, r: 1.35 + 1.55 * p)
            ctx.restoreGState()
        }

        // 4. 从右侧桂花枝缓缓飘落的金桂小花
        let ambientCount = level == .red ? 8 : (level == .yellow ? 5 : 4)
        let fallDur: CGFloat = 2.8
        for i in 0..<ambientCount {
            let t = ((phaseTime + CGFloat(i) * (fallDur / CGFloat(ambientCount)))
                .truncatingRemainder(dividingBy: fallDur)) / fallDur
            let startX = moonX + w * 0.14 + (CGFloat(i % 3) - 1.0) * (w * 0.14)
            let px = startX - 13.0 * t + sin(t * 5.8 + CGFloat(i) * 1.9) * 3.8
            let py = moonBaseY + drawH * 0.56 - t * (drawH * 0.52)
            let fade = t < 0.16 ? (t / 0.16) : (t > 0.72 ? max(0.0, (1.0 - t) / 0.28) : 1.0)
            let col = i % 2 == 0 ? NSColor.fromHex("#FFD54F") : NSColor.fromHex("#FFB300")
            drawOsmanthusFlower(
                ctx: ctx,
                cx: px,
                cy: py,
                r: 2.35,
                angle: t * 4.5 + CGFloat(i),
                color: col,
                alpha: 0.90 * fade
            )
        }

        ctx.restoreGState()
    }

    private static func drawFallbackMoon(ctx: CGContext, w: CGFloat, h: CGFloat) {
        ctx.setFillColor(NSColor.fromHex("#FFD54F").cgColor)
        ctx.fillEllipse(in: CGRect(x: -w * 0.36, y: h * 0.18, width: w * 0.72, height: w * 0.72))
    }

    // MARK: - 06_mid_autumn: 100% 满格满月清辉、星月紫金礼花与漫天金桂雨

    static func drawMidAutumnCelebration(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        // 1. 三簇中秋星夜紫金烟花绽放
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (goalX - 8.0,   baseY + 46.0, 0.00, 24.0, [NSColor.fromHex("#FFD54F"), NSColor.fromHex("#FFF3B0"), NSColor.fromHex("#B388FF")]),
            (goalX - 64.0,  baseY + 49.0, 0.24, 21.0, [NSColor.fromHex("#FFB300"), NSColor.fromHex("#FFE082"), NSColor.fromHex("#CEB5FF")]),
            (goalX - 118.0, baseY + 42.0, 0.48, 19.0, [NSColor.fromHex("#FFD54F"), NSColor.fromHex("#FFAB40"), NSColor.fromHex("#FFF8E1")]),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.75)

        // 2. 满天金桂花雨 + 月华星尘（从满月上方斜向洒向玉兔上空）
        let rainSpan = max(165.0, (goalX - runnerX) + 125.0)
        let rainDur: CGFloat = 2.5
        let palette = [
            NSColor.fromHex("#FFD54F"),
            NSColor.fromHex("#FFB300"),
            NSColor.fromHex("#FFE57F"),
            NSColor.fromHex("#FFF3B0"),
            NSColor.fromHex("#CEB5FF"),
        ]
        for i in 0..<24 {
            let phaseOff = CGFloat(i) * 0.133
            let t = ((celebrationTime + phaseOff).truncatingRemainder(dividingBy: rainDur)) / rainDur
            let seedX = CGFloat((i * 59 + 13) % 100) / 100.0
            let startX = goalX + 20.0 - seedX * rainSpan
            let drift = -32.0 * t + sin(t * 6.8 + CGFloat(i) * 1.5) * 7.0
            let px = startX + drift
            let py = baseY + 66.0 - t * 63.0
            let fade = t < 0.12 ? (t / 0.12) : (t > 0.78 ? max(0.0, (1.0 - t) / 0.22) : 1.0)
            let col = palette[i % palette.count]
            let spin = phaseTime * (i % 2 == 0 ? 2.8 : -2.4) + CGFloat(i) * 0.85

            if i % 4 == 0 {
                ctx.saveGState()
                ctx.setFillColor(col.withAlphaComponent(0.95 * fade).cgColor)
                drawStar4(ctx: ctx, cx: px, cy: py, r: 2.3 + CGFloat(i % 2) * 0.8)
                ctx.restoreGState()
            } else {
                let r: CGFloat = 2.6 + CGFloat(i % 3) * 0.65
                drawOsmanthusFlower(ctx: ctx, cx: px, cy: py, r: r, angle: spin, color: col, alpha: 0.94 * fade)
            }
        }
    }

    // MARK: - 4-Petal Golden Osmanthus Flower Primitive

    static func drawOsmanthusFlower(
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

        // 十字四瓣圆润金桂花（小尺寸也清晰辨认，不与樱花五瓣混淆）
        let petalR = r * 0.50
        let petalDist = r * 0.56
        let strokeCol = NSColor.fromHex("#B86B00", alpha: alpha * 0.72).cgColor
        let fillCol = color.withAlphaComponent(alpha).cgColor

        for p in 0..<4 {
            let a = CGFloat(p) * (.pi * 0.5)
            let px = cos(a) * petalDist
            let py = sin(a) * petalDist
            let rect = CGRect(x: px - petalR, y: py - petalR * 0.82, width: petalR * 2.0, height: petalR * 1.64)
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.rotate(by: a)
            let localRect = CGRect(x: -petalR, y: -petalR * 0.78, width: petalR * 2.0, height: petalR * 1.56)
            ctx.setFillColor(fillCol)
            ctx.fillEllipse(in: localRect)
            ctx.setStrokeColor(strokeCol)
            ctx.setLineWidth(0.45)
            ctx.strokeEllipse(in: localRect)
            ctx.restoreGState()
            _ = rect
        }

        // 暖橙金花蕊中心点
        let coreR = r * 0.28
        ctx.setFillColor(NSColor.fromHex("#FFF8DC", alpha: alpha * 0.95).cgColor)
        ctx.fillEllipse(in: CGRect(x: -coreR, y: -coreR, width: coreR * 2, height: coreR * 2))
        ctx.restoreGState()
    }
}
