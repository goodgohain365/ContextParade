import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 07_autumn_witch: 阵风炸毛包络（平顺乖巧 -> 极速"唰"弹跳炸开 -> 高频静电微颤 -> 柔顺收回）

    static func witchCatPuffFactor(phaseTime: CGFloat, swimEnergy: CGFloat) -> CGFloat {
        // 约每 1.90-2.25s 迎来一阵强魔力静电疾风：乖巧平顺 -> 极速"唰"夸张弹跳炸成海胆 -> 高频电颤 -> 柔顺收回
        let period: CGFloat = 2.25 - 0.35 * swimEnergy
        let phase = (phaseTime / period).truncatingRemainder(dividingBy: 1.0)
        let env: CGFloat
        if phase < 0.24 {
            env = 0.0
        } else if phase < 0.33 {
            // 0.18-0.20s 极速爆发弹跳冲顶（1.24 overshoot 强戏剧性受惊一激灵）
            let t = (phase - 0.24) / 0.09
            env = sin(t * (.pi * 0.5)) * (1.0 + 0.24 * sin(t * .pi))
        } else if phase < 0.74 {
            // 高峰夸张炸毛态并伴随剧烈起伏
            let hold = (phase - 0.33) / 0.41
            env = 0.98 + 0.09 * sin(hold * .pi * 4.0)
        } else {
            // 柔顺收毛回落
            let fall = (phase - 0.74) / 0.26
            env = cos(fall * (.pi * 0.5))
        }
        return max(0.0, min(1.24, env)) * (0.94 + 0.08 * swimEnergy)
    }

    // MARK: - 07_autumn_witch: 小猫夸张漫画风海胆排刺 + 双耳/头顶/双颊全周放射静电飞毛（画在贴图底层，无缝长出）

    /// 在 `HudView.drawRunnerSprite` 的局部坐标系（原点为贴图中心）中绘制猫身夸大锯齿排刺 + 全周放射长静电飞毛
    static func drawWitchCatBodyPuff(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        phaseTime: CGFloat,
        swimEnergy: CGFloat
    ) {
        let puff = witchCatPuffFactor(phaseTime: phaseTime, swimEnergy: swimEnergy)
        guard puff > 0.04 else { return }

        // 0. 极淡暖紫白静电底晕（增强炸毛瞬间膨胀存在感，深底提亮、浅底不糊）
        ctx.saveGState()
        let haloCenter = CGPoint(x: (0.818 - 0.5) * w, y: (0.565 - 0.5) * h)
        let haloAlpha = min(0.24, 0.20 * puff)
        let haloComps: [CGFloat] = [
            0.84, 0.66, 1.00, haloAlpha,
            1.00, 0.95, 0.85, 0.0,
        ]
        if let g = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: haloComps,
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawRadialGradient(
                g,
                startCenter: haloCenter,
                startRadius: h * 0.08,
                endCenter: haloCenter,
                endRadius: h * (0.36 + 0.08 * puff),
                options: []
            )
        }
        ctx.restoreGState()

        // 1. 全周夸张放射静电绒毛丝（双耳冲天、头顶呆毛、右颊横炸、弓背向上外扩；左侧略收敛避免戳到女巫头发）
        let bodyHairs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            // 左耳尖与左耳外缘冲天飞毛
            (0.784, 0.662, 138, 0.145, -10), (0.788, 0.686, 126, 0.185, -10),
            (0.793, 0.696, 114, 0.205,  -6), (0.802, 0.692, 100, 0.180,   8),
            // 头顶夸张炸立呆毛
            (0.824, 0.672, 102, 0.175, -12), (0.848, 0.672,  92, 0.215,   8),
            (0.870, 0.678,  82, 0.195, -10), (0.892, 0.684,  74, 0.175,  12),
            // 右耳尖冲天飞毛
            (0.904, 0.696,  72, 0.205,  -8), (0.912, 0.698,  56, 0.220,  10),
            (0.918, 0.680,  40, 0.190,  14), (0.923, 0.652,  26, 0.165,  14),
            // 右脸颊外炸长丝（贴合真实毛颊，自然蓬松外扩）
            (0.928, 0.608,  18, 0.180,  12), (0.934, 0.568,   6, 0.200,   8),
            (0.934, 0.534,  -8, 0.190,  -8), (0.924, 0.502, -24, 0.160, -14),
            // 弓背排刺间炸出长静电飞毛（偏上弧线，与猫尾错落不打架）
            (0.712, 0.456, 152, 0.140, -10), (0.720, 0.488, 138, 0.170, -10),
            (0.734, 0.516, 124, 0.190,  -8), (0.752, 0.534, 112, 0.180,   8),
            (0.768, 0.552, 104, 0.160,  10),
        ]
        drawStaticFurHairs(ctx: ctx, w: w, h: h, hairs: bodyHairs, puff: puff, phaseTime: phaseTime)

        // 2. 贴肤夸张实心锯齿大排刺（厚实蓬松的奶油大毛簇，与原画同色同棕边，无缝融合）
        let bodySpikes: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            // 臀后至弓背大排锯齿（主刺+副刺错落，微上扬不撞尾巴）
            (0.706, 0.418, 174, 0.082, 0.028),
            (0.712, 0.452, 156, 0.112, 0.035),
            (0.720, 0.486, 142, 0.130, 0.038),
            (0.733, 0.514, 128, 0.142, 0.040),
            (0.748, 0.532, 116, 0.132, 0.038),
            (0.764, 0.544, 108, 0.114, 0.034),
            (0.776, 0.574, 126, 0.096, 0.030),
            // 左耳外缘 + 左耳尖冲天刺
            (0.782, 0.654, 142, 0.102, 0.031),
            (0.791, 0.694, 114, 0.132, 0.035),
            // 头顶夸张倒竖毛簇
            (0.822, 0.671, 102, 0.110, 0.033),
            (0.848, 0.670,  90, 0.138, 0.038),
            (0.874, 0.677,  78, 0.116, 0.033),
            // 右耳尖 + 右耳外缘
            (0.908, 0.696,  64, 0.136, 0.035),
            (0.922, 0.654,  40, 0.108, 0.031),
            // 右脸颊夸张蓬松炸毛簇
            (0.928, 0.608,  22, 0.114, 0.034),
            (0.934, 0.562,   6, 0.130, 0.036),
            (0.930, 0.520, -10, 0.116, 0.034),
            (0.918, 0.486, -26, 0.092, 0.029),
        ]
        drawCrispFurSpikes(ctx: ctx, w: w, h: h, spikes: bodySpikes, puff: puff, phaseTime: phaseTime)
    }

    /// 在 `cat_tail.png` 同源旋转/缩放矩阵内紧贴底层绘制双侧超级瓶刷炸毛锯齿与长静电丝（100% 跟随猫尾摆动不脱节）
    static func drawWitchCatTailPuff(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        phaseTime: CGFloat,
        swimEnergy: CGFloat
    ) {
        let puff = witchCatPuffFactor(phaseTime: phaseTime, swimEnergy: swimEnergy)
        guard puff > 0.04 else { return }

        // 尾巴外弧 + 尾尖 + 内弧上部放射静电绒丝（左侧上扬收寸，与女巫头发留出清爽呼吸空间）
        let tailHairs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (0.660, 0.468, 178, 0.125,  10),
            (0.656, 0.520, 158, 0.145,  10),
            (0.660, 0.576, 142, 0.160,   8),
            (0.666, 0.630, 128, 0.175,  -8),
            (0.676, 0.672, 110, 0.195, -10),
            (0.698, 0.680,  82, 0.185,  10),
            (0.722, 0.658,  48, 0.160,  10),
        ]
        drawStaticFurHairs(ctx: ctx, w: w, h: h, hairs: tailHairs, puff: puff, phaseTime: phaseTime)

        // 尾巴 360° 蓬松瓶刷锯齿排刺（外弧上扬防撞女巫 + 尾尖冲天 + 内弧上部饱满）
        let tailSpikes: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            // 尾外弧锯齿（上扬 12-18°，留白不碰女巫发梢）
            (0.670, 0.438, 192, 0.076, 0.027),
            (0.658, 0.478, 172, 0.094, 0.031),
            (0.656, 0.522, 156, 0.106, 0.034),
            (0.660, 0.568, 144, 0.112, 0.035),
            (0.665, 0.616, 132, 0.116, 0.035),
            (0.668, 0.660, 116, 0.124, 0.035),
            // 尾尖冲天大毛刺
            (0.688, 0.680,  94, 0.128, 0.035),
            (0.710, 0.676,  66, 0.118, 0.033),
            // 尾内弧右侧上部（完整双侧超级瓶刷轮廓）
            (0.728, 0.648,  38, 0.105, 0.031),
            (0.735, 0.608,  16, 0.096, 0.029),
        ]
        drawCrispFurSpikes(ctx: ctx, w: w, h: h, spikes: tailSpikes, puff: puff, phaseTime: phaseTime)
    }

    private static func drawCrispFurSpikes(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        spikes: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)],
        puff: CGFloat,
        phaseTime: CGFloat
    ) {
        let fillAlpha = min(1.0, puff * 1.25)
        let strokeAlpha = min(0.98, puff * 1.12)
        let fillCol = NSColor(calibratedRed: 1.00, green: 0.968, blue: 0.892, alpha: fillAlpha).cgColor
        let strokeCol = NSColor(calibratedRed: 0.355, green: 0.208, blue: 0.155, alpha: strokeAlpha).cgColor

        ctx.saveGState()
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.setLineWidth(max(0.60, h * 0.0155))

        for (idx, (u, v, angDeg, lenH, hbH)) in spikes.enumerated() {
            // 炸毛波峰高频剧烈静电微颤，让每根锯齿毛刺像触电一样滋滋乱抖
            let trembleDeg = sin(phaseTime * 42.0 + CGFloat(idx) * 2.1) * (5.2 * puff)
            let rad = (angDeg + trembleDeg) * .pi / 180.0
            let dx = cos(rad)
            let dy = sin(rad)
            let nx = -dy
            let ny = dx

            let cx = (u - 0.5) * w
            let cy = (v - 0.5) * h
            // 根部深埋进猫轮廓内部 0.032*h，绝不出现断层或浮空
            let rx = cx - dx * (0.032 * h)
            let ry = cy - dy * (0.032 * h)
            let len = lenH * h * puff
            let hb = hbH * h * (0.72 + 0.28 * puff)

            let pL = CGPoint(x: rx + nx * hb, y: ry + ny * hb)
            let tip = CGPoint(x: cx + dx * len, y: cy + dy * len)
            let pR = CGPoint(x: rx - nx * hb, y: ry - ny * hb)

            ctx.setFillColor(fillCol)
            ctx.beginPath()
            ctx.move(to: pL)
            ctx.addLine(to: tip)
            ctx.addLine(to: pR)
            ctx.closePath()
            ctx.fillPath()

            // 只描外两侧斜边，根部不封口以自然融进猫背皮毛
            ctx.setStrokeColor(strokeCol)
            ctx.beginPath()
            ctx.move(to: pL)
            ctx.addLine(to: tip)
            ctx.addLine(to: pR)
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawStaticFurHairs(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        hairs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)],
        puff: CGFloat,
        phaseTime: CGFloat
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        let segs = 4
        for (idx, (u, v, angDeg, lenH, bendDeg)) in hairs.enumerated() {
            let trembleDeg = sin(phaseTime * 46.0 + CGFloat(idx) * 2.4) * (6.5 * puff)
            let rad = (angDeg + trembleDeg) * .pi / 180.0
            let bendRad = (angDeg + bendDeg + trembleDeg * 1.25) * .pi / 180.0

            let cx = (u - 0.5) * w
            let cy = (v - 0.5) * h
            let sx = cx - cos(rad) * (0.014 * h)
            let sy = cy - sin(rad) * (0.014 * h)
            let len = lenH * h * puff
            let midX = cx + cos(rad) * len * 0.52
            let midY = cy + sin(rad) * len * 0.52
            let tipX = cx + cos(bendRad) * len
            let tipY = cy + sin(bendRad) * len

            var prev = CGPoint(x: sx, y: sy)
            for s in 1...segs {
                let t = CGFloat(s) / CGFloat(segs)
                let mt = 1.0 - t
                let px = mt * mt * sx + 2.0 * mt * t * midX + t * t * tipX
                let py = mt * mt * sy + 2.0 * mt * t * midY + t * t * tipY
                let cur = CGPoint(x: px, y: py)
                let fade = pow(max(0.0, 1.0 - t * 0.82), 1.05) * min(1.0, puff)

                // 外层蓬松奶油绒丝（保障深色底毛茸茸极清晰）
                ctx.setStrokeColor(NSColor(calibratedRed: 1.00, green: 0.968, blue: 0.896, alpha: 0.90 * fade).cgColor)
                ctx.setLineWidth(max(0.45, (1.0 - t * 0.58) * 1.40))
                ctx.beginPath()
                ctx.move(to: prev)
                ctx.addLine(to: cur)
                ctx.strokePath()

                // 内层柔和焦糖棕绒丝（保障浅色底毛绒轻盈而不显得像黑针刺）
                ctx.setStrokeColor(NSColor(calibratedRed: 0.50, green: 0.33, blue: 0.24, alpha: 0.52 * fade).cgColor)
                ctx.setLineWidth(max(0.28, (1.0 - t * 0.64) * 0.56))
                ctx.beginPath()
                ctx.move(to: prev)
                ctx.addLine(to: cur)
                ctx.strokePath()

                prev = cur
            }
        }
        ctx.restoreGState()
    }

    // MARK: - 07_autumn_witch: 扫帚底魔力紫金气流与扫帚尾星火微粒

    static func drawWitchMagicUnderlay(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        phaseTime: CGFloat
    ) {
        // 1. 扫帚正下方悬空魔力紫->暖枫橙柔光晕（贴合魔幻紫->枫叶橙进度条色调）
        let auraCenterX = x + w * 0.48
        let auraCenterY = baseY + 4.2
        ctx.saveGState()
        let glowComps: [CGFloat] = [
            0.75, 0.43, 1.00, 0.26 + 0.14 * swimEnergy,
            1.00, 0.54, 0.24, 0.0,
        ]
        if let g = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: glowComps,
            locations: [0, 1],
            count: 2
        ) {
            ctx.translateBy(x: auraCenterX, y: auraCenterY)
            ctx.scaleBy(x: 1.75, y: 0.36)
            ctx.drawRadialGradient(
                g,
                startCenter: .zero,
                startRadius: 1.0,
                endCenter: .zero,
                endRadius: w * 0.32,
                options: []
            )
        }
        ctx.restoreGState()

        // 2. 三缕向后轻掠的紫金魔力飞行气流风线
        let lineColors = ["#B388FF", "#FFAB40", "#C06EFF"]
        for idx in 0..<3 {
            let speed = 1.95 + 1.15 * swimEnergy + CGFloat(idx) * 0.18
            let p = (phaseTime * speed + CGFloat(idx) * 0.34).truncatingRemainder(dividingBy: 1.0)
            let alpha = sin(p * .pi) * (0.36 + 0.28 * swimEnergy)
            if alpha < 0.04 { continue }
            let startX = x + w * (0.28 + CGFloat(idx) * 0.22) - p * (11.0 + 7.0 * swimEnergy)
            let len: CGFloat = 9.5 + 5.5 * swimEnergy
            let wy = baseY + 2.2 + CGFloat(idx) * 2.1 + sin(phaseTime * 4.2 + CGFloat(idx) * 2.0) * 0.75

            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(lineColors[idx], alpha: alpha).cgColor)
            ctx.setLineWidth(idx == 0 ? 1.3 : 1.0)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: startX, y: wy))
            ctx.addQuadCurve(
                to: CGPoint(x: startX - len, y: wy - 0.6),
                control: CGPoint(x: startX - len * 0.5, y: wy + (idx == 1 ? -1.4 : 1.6))
            )
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    static func drawWitchMagicOverlay(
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
        // 1. 扫帚尾端洒出的暖橙金与魔幻紫星火微粒（锚点随 sin(tailPhase) 与扫把草刷同步上下飘荡）
        let tailWave = sin(tailPhase)
        let tailSwingOffsetY = -tailWave * (h * 0.09)
        let sparkPalette = ["#FFD54F", "#FF8A3D", "#C06EFF", "#FFF176"]
        for i in 0..<5 {
            let t = (phaseTime * (1.80 + 0.95 * swimEnergy) + CGFloat(i) * 0.20)
                .truncatingRemainder(dividingBy: 1.0)
            let fade = sin(t * .pi)
            if fade < 0.06 { continue }
            let px = x + w * (0.09 + CGFloat(i % 2) * 0.07) - t * (14.0 + 8.5 * swimEnergy)
            let basePy = y + h * (0.15 + CGFloat(i % 4) * 0.045) + tailSwingOffsetY * (1.0 - t * 0.45)
            let py = basePy + sin(tailPhase * 0.85 + t * 4.8 + CGFloat(i) * 1.5) * 2.1
            let col = NSColor.fromHex(sparkPalette[i % sparkPalette.count])

            ctx.saveGState()
            if i % 2 == 0 {
                ctx.setFillColor(col.withAlphaComponent(0.92 * fade).cgColor)
                drawStar4(ctx: ctx, cx: px, cy: py, r: (1.5 + 1.2 * (1.0 - t)) * (0.85 + 0.25 * swimEnergy))
            } else {
                let r = (1.55 - 0.55 * t) * (0.85 + 0.25 * swimEnergy)
                ctx.setFillColor(col.withAlphaComponent(0.86 * fade).cgColor)
                ctx.fillEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2))
            }
            ctx.restoreGState()
        }

        // 2. 小猫炸毛波峰伴随噼啪迷你紫金电弧 + 4 颗蹦出式魔法静电星芒（极具漫画喜剧张力）
        let puff = witchCatPuffFactor(phaseTime: phaseTime, swimEnergy: swimEnergy)
        if puff > 0.38 {
            ctx.saveGState()
            ctx.translateBy(x: x + w * 0.5, y: y + h * 0.5)
            ctx.rotate(by: tiltDeg * .pi / 180.0)
            ctx.translateBy(x: -w * 0.5, y: -h * 0.5)

            let sparkAlpha = min(1.0, (puff - 0.38) / 0.50)

            // 2A. 3 道间歇频闪迷你静电小闪电（尾巴顶 / 弓背上方 / 头顶右上方）
            let zaps: [(CGFloat, CGFloat, CGFloat, CGFloat, String)] = [
                (0.675, 0.765, 118, 0.115, "#FFD54F"),
                (0.752, 0.650, 128, 0.110, "#C06EFF"),
                (0.862, 0.805,  84, 0.125, "#FFF176"),
            ]
            for (zi, (zu, zv, zAng, zLenH, zHex)) in zaps.enumerated() {
                let blink = sin(phaseTime * 28.0 + CGFloat(zi) * 2.2)
                if blink < -0.15 { continue }
                let za = sparkAlpha * (0.55 + 0.45 * max(0.0, blink))
                let rad = zAng * .pi / 180.0
                let dx = cos(rad)
                let dy = sin(rad)
                let nx = -dy
                let ny = dx
                let len = zLenH * h * (0.85 + 0.25 * puff)
                let p0 = CGPoint(x: zu * w, y: zv * h)
                let p1 = CGPoint(x: p0.x + dx * len * 0.38 + nx * 1.8, y: p0.y + dy * len * 0.38 + ny * 1.8)
                let p2 = CGPoint(x: p0.x + dx * len * 0.66 - nx * 1.9, y: p0.y + dy * len * 0.66 - ny * 1.9)
                let p3 = CGPoint(x: p0.x + dx * len, y: p0.y + dy * len)

                // 外圈紫金微光 + 内芯锐利闪电线（深浅底均一眼可见）
                ctx.setLineCap(.round)
                ctx.setLineJoin(.miter)
                ctx.setStrokeColor(NSColor.fromHex("#7B4AE2", alpha: 0.72 * za).cgColor)
                ctx.setLineWidth(1.85)
                ctx.beginPath()
                ctx.move(to: p0); ctx.addLine(to: p1); ctx.addLine(to: p2); ctx.addLine(to: p3)
                ctx.strokePath()

                ctx.setStrokeColor(NSColor.fromHex(zHex, alpha: 0.96 * za).cgColor)
                ctx.setLineWidth(0.95)
                ctx.beginPath()
                ctx.move(to: p0); ctx.addLine(to: p1); ctx.addLine(to: p2); ctx.addLine(to: p3)
                ctx.strokePath()
            }

            // 2B. 4 颗向外蹦开的紫金静电四芒星芒
            let stars: [(CGFloat, CGFloat, CGFloat, String)] = [
                (0.642, 0.720, 1.95, "#C06EFF"),
                (0.738, 0.640, 2.25, "#FFD54F"),
                (0.848, 0.840, 2.35, "#C06EFF"),
                (0.975, 0.610, 1.85, "#FFD54F"),
            ]
            for (si, (su, sv, sr, sHex)) in stars.enumerated() {
                let tw = 0.72 + 0.28 * sin(phaseTime * 22.0 + CGFloat(si) * 1.7)
                let r = (sr * sparkAlpha + 0.35) * tw
                let pop = puff * 1.6
                let sx = su * w + (su - 0.80) * pop * 2.2
                let sy = sv * h + (sv - 0.56) * pop * 2.2
                ctx.setFillColor(NSColor.fromHex(sHex, alpha: 0.94 * sparkAlpha).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: r)
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 07_autumn_witch: 星光魔法尘与旋转秋日小枫叶拖尾

    static func drawWitchMagicTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(112.0, max(18.0, sleighLeft - trackX0 + 16.0))

        // 1. 两缕魔幻紫与秋枫金魔法丝带流光
        for wIdx in 0..<2 {
            let phase = (phaseTime * 2.15 + CGFloat(wIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let wxEnd = sleighLeft + 9.0 - phase * min(52.0, trailLen * 0.58)
            let wxStart = max(trackX0, wxEnd - 19.0)
            if wxEnd - wxStart > 4.0 {
                let wy = baseY + (wIdx == 0 ? 18.5 : 10.5) + sin(phaseTime * 4.4 + CGFloat(wIdx) * 2.1) * 2.1
                let wAlpha = sin(phase * .pi) * 0.48
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex(wIdx == 0 ? "#C06EFF" : "#FF9E40", alpha: wAlpha).cgColor)
                ctx.setLineWidth(wIdx == 0 ? 1.2 : 0.95)
                ctx.setLineCap(.round)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: wxStart, y: wy))
                ctx.addQuadCurve(
                    to: CGPoint(x: wxEnd, y: wy + 1.0),
                    control: CGPoint(x: (wxStart + wxEnd) * 0.5, y: wy + (wIdx == 0 ? 3.2 : -2.4))
                )
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 2. 14 枚魔法四芒/五芒星尘 + 旋转红橙小枫叶混合拖尾（深浅底均清晰）
        let palette: [NSColor] = trailColors.isEmpty
            ? [
                NSColor.fromHex("#C06EFF"),
                NSColor.fromHex("#FFD54F"),
                NSColor.fromHex("#FF8A3D"),
                NSColor.fromHex("#FF5252"),
            ]
            : trailColors
        let leafPalette = [
            NSColor.fromHex("#FF7043"),
            NSColor.fromHex("#FF5252"),
            NSColor.fromHex("#FF9800"),
            NSColor.fromHex("#E64A19"),
        ]
        let count = 14
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 1.95).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 8.0 - frac * trailLen
            if sx < trackX0 { continue }
            let wave = sin(phaseTime * 3.7 + CGFloat(k) * 1.4) * 6.8
            let driftY = 14.5 + 7.0 * sin(CGFloat(k) * 2.05) + wave * (0.42 + 0.58 * frac)
            let sy = max(baseY + 3.8, baseY + driftY)
            let fade = max(0.0, 1.0 - frac)
            let alpha = 0.94 * fade
            let col = palette[k % palette.count]
            let angle = phaseTime * (k % 2 == 0 ? 2.4 : -2.1) + CGFloat(k) * 0.9

            if k % 3 == 1 {
                // 清晰红橙秋日小枫叶（带深栗细边，白底/黑底均锐利）
                let leafR = 2.6 + 1.55 * fade
                let leafCol = leafPalette[k % leafPalette.count]
                drawMapleLeaf(ctx: ctx, cx: sx, cy: sy, r: leafR, angle: angle, color: leafCol, alpha: alpha)
            } else if k % 3 == 0 {
                // 闪烁四芒魔法星尘（叠微细深紫边提升浅底辨识度）
                let sr = 1.85 + 1.7 * fade
                ctx.saveGState()
                ctx.setFillColor(col.withAlphaComponent(alpha).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: sr)
                ctx.restoreGState()
            } else {
                // 迷你五芒魔法金星
                let rOuter = 1.65 + 1.35 * fade
                drawStar5(ctx: ctx, cx: sx, cy: sy, rOuter: rOuter, rInner: rOuter * 0.44, color: col.withAlphaComponent(alpha))
            }
        }
    }

    // MARK: - Glossy Witch Cauldron Potion Bubble Primitive

    static func drawPotionBubble(
        ctx: CGContext,
        cx: CGFloat,
        cy: CGFloat,
        r: CGFloat,
        color: NSColor,
        alpha: CGFloat
    ) {
        guard alpha > 0.04, r > 0.4 else { return }
        ctx.saveGState()
        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2.0, height: r * 2.0)
        ctx.setFillColor(color.withAlphaComponent(alpha * 0.56).cgColor)
        ctx.fillEllipse(in: rect)

        let rimCol = color.blended(withFraction: 0.45, of: .black) ?? color
        ctx.setStrokeColor(rimCol.withAlphaComponent(alpha * 0.85).cgColor)
        ctx.setLineWidth(0.65)
        ctx.strokeEllipse(in: rect)

        // 左上角晶莹白色高光点（深底浅底均清晰透亮）
        let hiR = max(0.45, r * 0.32)
        ctx.setFillColor(NSColor.white.withAlphaComponent(alpha * 0.92).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - r * 0.42 - hiR * 0.5, y: cy + r * 0.36 - hiR * 0.5, width: hiR * 1.4, height: hiR * 1.1))
        ctx.restoreGState()
    }

    // MARK: - Crisp 5-Lobe Autumn Maple Leaf Primitive

    static func drawMapleLeaf(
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

        // 五角秋枫叶轮廓（小尺寸亦一眼辨认，带深栗细边保证深浅双底清晰）
        let pts: [(CGFloat, CGFloat)] = [
            ( 0.00,  1.08),
            ( 0.20,  0.48),
            ( 0.86,  0.54),
            ( 0.44,  0.08),
            ( 0.76, -0.34),
            ( 0.22, -0.34),
            ( 0.00, -0.58),
            (-0.22, -0.34),
            (-0.76, -0.34),
            (-0.44,  0.08),
            (-0.86,  0.54),
            (-0.20,  0.48),
        ]
        ctx.beginPath()
        for (idx, pt) in pts.enumerated() {
            let p = CGPoint(x: pt.0 * r, y: pt.1 * r)
            if idx == 0 { ctx.move(to: p) } else { ctx.addLine(to: p) }
        }
        ctx.closePath()
        ctx.setFillColor(color.withAlphaComponent(alpha).cgColor)
        ctx.setStrokeColor(NSColor.fromHex("#6D2310", alpha: alpha * 0.72).cgColor)
        ctx.setLineWidth(0.45)
        ctx.drawPath(using: .fillStroke)

        // 细小叶柄
        ctx.setStrokeColor(NSColor.fromHex("#5D1E0E", alpha: alpha * 0.82).cgColor)
        ctx.setLineWidth(0.6)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0.0, y: -0.52 * r))
        ctx.addLine(to: CGPoint(x: 0.0, y: -1.02 * r))
        ctx.strokePath()
        ctx.restoreGState()
    }
}
