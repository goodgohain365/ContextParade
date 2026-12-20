import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 02_spring_festival: 铜钱 & 金元宝星火拖尾

    static func drawSpringCoinsTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(88.0, max(16.0, sleighLeft - trackX0 + 14.0))
        let count = 10
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 2.1).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 6.0 - frac * trailLen
            if sx < trackX0 { continue }
            let wave = sin(phaseTime * 4.4 + CGFloat(k) * 1.25) * 5.8
            let sy = baseY + 10.8 + wave * (0.42 + 0.58 * frac)
            let fade = max(0.0, 1.0 - frac)
            let alpha = 0.92 * fade

            if k % 3 == 0 {
                drawMiniCoin(ctx: ctx, cx: sx, cy: sy, r: 2.2 + 1.4 * fade, alpha: alpha)
            } else if k % 3 == 1 {
                drawMiniIngot(ctx: ctx, cx: sx, cy: sy, scale: 0.65 + 0.45 * fade, alpha: alpha)
            } else {
                let col = trailColors.isEmpty ? NSColor.fromHex("#FFD54F") : trailColors[k % trailColors.count]
                ctx.saveGState()
                ctx.setFillColor(col.withAlphaComponent(alpha).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: 1.6 + 1.8 * fade)
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 02_spring_festival: 终点聚宝盆（高颜值贴图 + 三态金光与元宝闪烁）

    static func drawSpringTreasureBowl(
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
            return 1.12
        }()
        let w = min(60.0, h * aspect)
        let drawH = w / aspect
        let bowlX = centerX - 6.5
        let glowCenterY = baseY + drawH * 0.56

        ctx.saveGState()

        // 1. 聚宝盆背后三态金光晕
        let haloR: CGFloat = level == .red ? (29.5 + 4.5 * sin(phaseTime * 8.0))
            : (level == .yellow ? (24.5 + 3.2 * sin(phaseTime * 4.8)) : 19.5)
        let haloAlpha: CGFloat = level == .red ? 0.72 : (level == .yellow ? 0.54 : 0.36)
        let haloComps: [CGFloat] = level == .red
            ? [1.0, 0.88, 0.30, haloAlpha, 1.0, 0.35, 0.18, 0.0]
            : [1.0, 0.86, 0.30, haloAlpha, 1.0, 0.68, 0.14, 0.0]
        if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: haloComps, locations: [0, 1], count: 2) {
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: bowlX, y: glowCenterY), startRadius: 2.0,
                                   endCenter: CGPoint(x: bowlX, y: glowCenterY), endRadius: haloR, options: [])
        }

        // 2. 聚宝盆贴图主体（100% 满格时轻微欢快脉动）
        let bounceScale: CGFloat = level == .red ? (1.0 + 0.045 * abs(sin(phaseTime * 7.5))) : 1.0
        ctx.saveGState()
        ctx.translateBy(x: bowlX, y: baseY)
        ctx.scaleBy(x: bounceScale, y: bounceScale)
        if let cg = goalSprite {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: 0, width: w, height: drawH))
        } else {
            drawFallbackTreasureBowl(ctx: ctx, w: w, h: drawH)
        }
        ctx.restoreGState()

        // 3. 盆口元宝堆上的珠光宝气四芒星闪烁
        let glints: [(CGFloat, CGFloat, CGFloat)] = [
            (-w * 0.24, drawH * 0.84, 0.0),
            ( w * 0.04, drawH * 0.94, 2.1),
            ( w * 0.26, drawH * 0.78, 4.2),
        ]
        let glintSpeed: CGFloat = level == .red ? 8.5 : (level == .yellow ? 5.2 : 3.2)
        for (gx, gy, ph) in glints {
            let p = max(0.0, sin(phaseTime * glintSpeed + ph))
            if p < 0.15 { continue }
            let r = (1.8 + 2.3 * p) * (level == .red ? 1.25 : 1.0)
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex("#FFF6C4", alpha: 0.92 * p).cgColor)
            drawStar4(ctx: ctx, cx: bowlX + gx, cy: baseY + gy, r: r)
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawFallbackTreasureBowl(ctx: CGContext, w: CGFloat, h: CGFloat) {
        let bowl = NSBezierPath(ovalIn: CGRect(x: -w * 0.45, y: 2, width: w * 0.90, height: h * 0.65))
        NSColor.fromHex("#D91E2A").setFill()
        bowl.fill()
        NSColor.fromHex("#FFD54F").setStroke()
        bowl.lineWidth = 1.6
        bowl.stroke()
        drawMiniIngot(ctx: ctx, cx: 0, cy: h * 0.66, scale: 1.6, alpha: 1.0)
    }

    // MARK: - 02_spring_festival: 100% 春节红金烟花 + 聚宝盆喷涌元宝铜钱雨

    static func drawSpringFireworks(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        let bowlX = goalX - 6.5
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (bowlX - 4.0,   baseY + 48.0, 0.00, 24.0, [NSColor.fromHex("#FF2E3B"), NSColor.fromHex("#FFD54F"), NSColor.fromHex("#FFF6C4")]),
            (bowlX - 54.0,  baseY + 46.0, 0.20, 22.0, [NSColor.fromHex("#FF6D00"), NSColor.fromHex("#FFE066"), NSColor.fromHex("#FF3B47")]),
            (bowlX - 104.0, baseY + 40.0, 0.42, 20.0, [NSColor.fromHex("#FFD740"), NSColor.fromHex("#FF5252"), NSColor.fromHex("#FFB300")]),
        ]
        let loopDur: CGFloat = 1.55
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: loopDur)

        // 聚宝盆口欢快喷涌 + 财神抛洒大量金元宝 & 古铜钱
        let drops: [(Bool, Bool, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (false, true,  -34, 50, -165, 0.00),
            (false, false, -14, 54,  180, 0.08),
            (false, true,    8, 52, -150, 0.16),
            (false, false,  22, 44,  175, 0.24),
            (false, true,  -24, 46,  140, 0.34),
            (true,  true,  -42, 44, -170, 0.05),
            (true,  false, -12, 50,  160, 0.18),
            (true,  true,   18, 44, -145, 0.28),
        ]
        for (fromRunner, isIngot, vx, vy, rspd, dt0) in drops {
            let raw = celebrationTime - dt0 * loopDur
            if raw < 0 { continue }
            let lt = raw.truncatingRemainder(dividingBy: loopDur) / loopDur
            let ox = fromRunner ? runnerX : bowlX
            let oy = fromRunner ? (baseY + 22.5) : (baseY + 34.0)
            let gx = ox + vx * 0.78 * lt
            let gy = oy + (vy * 0.76 * lt - 38.0 * lt * lt)
            let fade = lt < 0.62 ? 1.0 : max(0.0, (1.0 - lt) / 0.38)
            ctx.saveGState()
            ctx.translateBy(x: gx, y: gy)
            ctx.rotate(by: rspd * lt * .pi / 180.0)
            if isIngot {
                drawMiniIngot(ctx: ctx, cx: 0, cy: 0, scale: 1.24, alpha: fade)
            } else {
                drawMiniCoin(ctx: ctx, cx: 0, cy: 0, r: 3.6, alpha: fade)
            }
            ctx.restoreGState()
        }

        // 聚宝盆口红金鞭炮星火闪烁
        let crackleSeed = Int(floor(phaseTime * 16.0))
        for j in 0..<4 {
            let ang = CGFloat((crackleSeed * 37 + j * 89) % 360) * .pi / 180.0
            let dist = 12.0 + CGFloat((crackleSeed * 19 + j * 23) % 16)
            let cx = bowlX + cos(ang) * dist
            let cy = baseY + 32.0 + sin(ang) * dist * 0.75
            ctx.saveGState()
            ctx.setFillColor((j % 2 == 0 ? NSColor.fromHex("#FF3B30") : NSColor.fromHex("#FFE066")).withAlphaComponent(0.9).cgColor)
            ctx.fill(CGRect(x: cx - 1.6, y: cy - 1.0, width: 3.2, height: 2.0))
            ctx.restoreGState()
        }
    }

    // MARK: - Mini Coin & Gold Ingot Primitives

    static func drawMiniCoin(ctx: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, alpha: CGFloat) {
        guard alpha > 0.04 else { return }
        ctx.saveGState()
        ctx.setFillColor(NSColor.fromHex("#FFD54F", alpha: alpha).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        ctx.setStrokeColor(NSColor.fromHex("#C47F00", alpha: alpha).cgColor)
        ctx.setLineWidth(0.75)
        ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        let hole = r * 0.56
        ctx.setFillColor(NSColor.fromHex("#B71C1C", alpha: alpha * 0.85).cgColor)
        ctx.fill(CGRect(x: cx - hole / 2, y: cy - hole / 2, width: hole, height: hole))
        ctx.restoreGState()
    }

    static func drawMiniIngot(ctx: CGContext, cx: CGFloat, cy: CGFloat, scale: CGFloat, alpha: CGFloat) {
        guard alpha > 0.04 else { return }
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.scaleBy(x: scale, y: scale)
        let boat = NSBezierPath()
        boat.move(to: CGPoint(x: -4.2, y: 0.6))
        boat.curve(to: CGPoint(x: 4.2, y: 0.6), controlPoint1: CGPoint(x: -2.0, y: -1.0), controlPoint2: CGPoint(x: 2.0, y: -1.0))
        boat.line(to: CGPoint(x: 2.8, y: -2.2))
        boat.line(to: CGPoint(x: -2.8, y: -2.2))
        boat.close()
        NSColor.fromHex("#FFB300", alpha: alpha).setFill()
        boat.fill()
        NSColor.fromHex("#9E5E00", alpha: alpha).setStroke()
        boat.lineWidth = 0.65
        boat.stroke()
        let dome = NSBezierPath(ovalIn: CGRect(x: -2.2, y: -0.4, width: 4.4, height: 2.8))
        NSColor.fromHex("#FFE066", alpha: alpha).setFill()
        dome.fill()
        ctx.restoreGState()
    }
}
