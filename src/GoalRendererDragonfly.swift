import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 05_summer_dragonfly: 蜻蜓点水统一相位引擎（尾巴弯折点水 ↔ 触水同心涟漪与水珠严丝合缝同步）

    static func dragonflyDipState(phaseTime: CGFloat, period: CGFloat) -> (dipFactor: CGFloat, sinceTouch: CGFloat) {
        let safePeriod: CGFloat = max(0.8, period)
        let cycleT: CGFloat = (phaseTime / safePeriod).truncatingRemainder(dividingBy: 1.0)
        let tTouch: CGFloat = 0.62
        let dipFactor: CGFloat
        if cycleT < 0.42 {
            // 平飞滑翔：极轻柔的呼吸感
            dipFactor = 0.04 * (0.5 + 0.5 * sin(cycleT / 0.42 * .pi))
        } else if cycleT < tTouch {
            // 0.42 -> 0.62: 优雅加速向下压尾点水
            let u: CGFloat = (cycleT - 0.42) / (tTouch - 0.42)
            dipFactor = 0.5 - 0.5 * cos(u * .pi)
        } else if cycleT < 0.80 {
            // 0.62 -> 0.80: 轻盈回弹抬尾
            let u: CGFloat = (cycleT - tTouch) / (0.80 - tTouch)
            dipFactor = pow(1.0 - u, 1.55)
        } else {
            dipFactor = 0.0
        }
        // 距离最近一次尾尖点水的时间占比 [0, 1)
        let sinceTouch: CGFloat = (cycleT - tTouch + 1.0).truncatingRemainder(dividingBy: 1.0)
        return (dipFactor, sinceTouch)
    }

    // MARK: - 05_summer_dragonfly: 尾尖触水瞬间激起的碧青同心涟漪（底层）与蹦起晶莹水珠（前景）

    static func drawDragonflyUnderlay(
        ctx: CGContext,
        skin: SkinConfig,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        baseY: CGFloat,
        swimEnergy: CGFloat,
        phaseTime: CGFloat
    ) {
        let period: CGFloat = skin.abdomenDipPeriod ?? 1.85
        let (_, sinceTouch) = dragonflyDipState(phaseTime: phaseTime, period: period)

        // 1. 尾尖真实触水点（x + 0.085*w）激起的 2 圈清晰碧青/冰白同心涟漪（触水后 0..0.76 周期扩散）
        let ringDelays: [CGFloat] = [0.0, 0.12]
        for (idx, delay) in ringDelays.enumerated() {
            let localAge: CGFloat = sinceTouch - delay
            if localAge < 0.0 || localAge > 0.68 { continue }
            let p: CGFloat = localAge / 0.68
            let easeOut: CGFloat = 1.0 - pow(1.0 - p, 2.2)
            let fade: CGFloat = pow(1.0 - p, 1.25) * (idx == 0 ? 0.88 : 0.62)
            if fade < 0.03 { continue }

            // 涟漪在触水点产生，并随蜻蜓前飞相对略微向左后方飘退
            let rx: CGFloat = x + w * 0.085 - easeOut * (8.6 + 4.1 * swimEnergy)
            let ry: CGFloat = baseY + 0.8
            let radX: CGFloat = 2.4 + easeOut * (idx == 0 ? 13.6 : 10.0)
            let radY: CGFloat = 0.85 + easeOut * (idx == 0 ? 2.5 : 1.85)

            ctx.saveGState()
            let strokeHex = (idx == 0) ? "#64E8D8" : "#D6FAFF"
            ctx.setStrokeColor(NSColor.fromHex(strokeHex, alpha: fade).cgColor)
            ctx.setLineWidth((idx == 0 ? 1.35 : 1.0) * (1.0 - p * 0.45))
            ctx.strokeEllipse(in: CGRect(x: rx - radX, y: ry - radY, width: radX * 2.0, height: radY * 2.0))
            ctx.restoreGState()
        }

        // 2. 极轻柔的掠水水面倒影微光（让蜻蜓悬飞于荷塘水面上更有层次感）
        let skimAlpha: CGFloat = 0.16 + 0.08 * sin(phaseTime * 3.2)
        ctx.saveGState()
        ctx.setFillColor(NSColor.fromHex("#80F4E8", alpha: skimAlpha).cgColor)
        ctx.fillEllipse(in: CGRect(x: x + w * 0.36, y: baseY - 0.5, width: w * 0.42, height: 2.0))
        ctx.restoreGState()
    }

    static func drawDragonflyOverlay(
        ctx: CGContext,
        skin: SkinConfig,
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
        let period: CGFloat = skin.abdomenDipPeriod ?? 1.85
        let (_, sinceTouch) = dragonflyDipState(phaseTime: phaseTime, period: period)

        // 1. 尾尖点水瞬间（sinceTouch < 0.30）在触水点蹦起 3 颗清透小水珠（抛物线跃起回落）
        if sinceTouch < 0.30 {
            let t: CGFloat = sinceTouch / 0.30
            let touchX: CGFloat = x + w * 0.085
            let drops: [(CGFloat, CGFloat, CGFloat)] = [
                (-6.6, 6.5, 1.40),  // 左上水珠
                ( 1.1, 8.5, 1.68),  // 中央主水珠
                ( 6.0, 5.6, 1.24),  // 右上小水珠
            ]
            let fade: CGFloat = sin(t * .pi)
            if fade > 0.05 {
                for (i, (vx, peakH, radius)) in drops.enumerated() {
                    let dx: CGFloat = vx * t
                    let dy: CGFloat = 4.0 * peakH * t * (1.0 - t)
                    let tint = (i == 1) ? NSColor.fromHex("#B8F8FF") : NSColor.fromHex("#64E8D8")
                    drawDewdrop(
                        ctx: ctx,
                        cx: touchX + dx,
                        cy: baseY + 1.4 + dy,
                        r: radius * (0.85 + 0.25 * fade),
                        tint: tint,
                        alpha: fade * 0.92
                    )
                }
            }
        }

        // 2. 翅膀高抬时翼缘偶尔闪过 1 颗极精致的琉璃微晶光（不遮挡薄纱翼面）
        let glint: CGFloat = max(0.0, sin(phaseTime * 5.8))
        let wingUp: CGFloat = sin(tailPhase + 0.55)
        if glint > 0.55 && wingUp > 0.20 {
            ctx.saveGState()
            ctx.translateBy(x: x + w * 0.5, y: y + h * 0.5)
            ctx.rotate(by: tiltDeg * .pi / 180.0)
            let gx: CGFloat = (0.25 - 0.5) * w
            let gy: CGFloat = (0.88 - 0.5) * h
            ctx.setFillColor(NSColor.fromHex("#E6FDFF", alpha: (glint - 0.55) / 0.45 * 0.78).cgColor)
            drawStar4(ctx: ctx, cx: gx, cy: gy, r: 1.7 * glint)
            ctx.restoreGState()
        }
    }

    // MARK: - 05_summer_dragonfly: 水光露珠与微光萤火拖尾

    static func drawDragonflyTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(106.0, max(18.0, sleighLeft - trackX0 + 18.0))

        // 1. 两缕清透夏风琉璃气流线
        for wIdx in 0..<2 {
            let phase = (phaseTime * 2.3 + CGFloat(wIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let wxEnd = sleighLeft + 10.0 - phase * min(48.0, trailLen * 0.56)
            let wxStart = max(trackX0, wxEnd - 17.0)
            if wxEnd - wxStart > 4.0 {
                let wy = baseY + (wIdx == 0 ? 7.6 : 13.8) + sin(phaseTime * 5.2 + CGFloat(wIdx) * 2.2) * 1.5
                let wAlpha = sin(phase * .pi) * 0.42
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex(wIdx == 0 ? "#80F4E8" : "#B8EEFF", alpha: wAlpha).cgColor)
                ctx.setLineWidth(1.05)
                ctx.setLineCap(.round)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: wxStart, y: wy))
                ctx.addQuadCurve(
                    to: CGPoint(x: wxEnd, y: wy + 1.1),
                    control: CGPoint(x: (wxStart + wxEnd) * 0.5, y: wy - 2.2)
                )
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 2. 水光露珠（带白色高光）+ 暖柠微光萤火交替拖尾
        let count = 11
        for i in 0..<count {
            let seed = CGFloat(i) * 1.43
            let speed: CGFloat = (i % 3 == 0) ? 1.15 : 1.55
            let age = (phaseTime * speed + CGFloat(i) / CGFloat(count)).truncatingRemainder(dividingBy: 1.0)
            let px = sleighLeft + 8.0 - age * trailLen
            if px < trackX0 - 4 { continue }

            let isFirefly = (i % 3 == 0)
            let py: CGFloat
            if isFirefly {
                py = baseY + 10.5 + sin(age * 6.0 + seed) * 5.0 + age * 3.5
            } else {
                py = baseY + 6.5 + sin(age * .pi) * (6.5 + CGFloat(i % 4) * 2.0) + cos(seed) * 1.8
            }

            let alpha = sin(age * .pi) * (isFirefly ? 0.92 : 0.88)
            if alpha < 0.04 { continue }

            if isFirefly {
                // 夏夜萤火虫：柔和柠檬金光晕 + 亮白暖芯
                let pulse = 0.72 + 0.28 * sin(phaseTime * 8.5 + seed * 2.0)
                let glowR: CGFloat = (3.6 + 1.4 * pulse) * (1.0 - age * 0.25)
                let coreR: CGFloat = 1.45 * pulse
                ctx.saveGState()
                ctx.setFillColor(NSColor.fromHex("#FFF176", alpha: alpha * 0.34 * pulse).cgColor)
                ctx.fillEllipse(in: CGRect(x: px - glowR, y: py - glowR, width: glowR * 2, height: glowR * 2))
                ctx.setFillColor(NSColor.fromHex("#FFFDE7", alpha: alpha * pulse).cgColor)
                ctx.fillEllipse(in: CGRect(x: px - coreR, y: py - coreR, width: coreR * 2, height: coreR * 2))
                ctx.restoreGState()
            } else {
                // 水光露珠：清透青蓝水珠 + 左上高光点
                let col = trailColors.isEmpty ? NSColor.fromHex("#80F4E8") : trailColors[i % trailColors.count]
                let r: CGFloat = (2.1 + CGFloat(i % 3) * 0.55) * (1.0 - age * 0.28)
                drawDewdrop(ctx: ctx, cx: px, cy: py, r: r, tint: col, alpha: alpha)
            }
        }
    }

    // MARK: - 05_summer_dragonfly: 非对称三阶梯高挑荷花丛与稀疏错落荷叶终点摆件（水根锚定水平切变随风轻摇）

    static func drawLotusPondGoal(
        ctx: CGContext,
        goalSprite: CGImage?,
        goalHeight: CGFloat,
        centerX: CGFloat,
        baseY: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        let pulse = 0.5 + 0.5 * sin(phaseTime * (level == .red ? 7.0 : (level == .yellow ? 4.4 : 2.5)))
        let lotusX: CGFloat = centerX - 6.0
        let lotusBaseY: CGFloat = baseY - 2.0

        // 水根锚定夏风切变（底部两片非对称浮荷叶稳贴水面不翘角，上方修长荷茎与三阶梯荷花随风轻摇）
        let swayAmp: CGFloat
        let swaySpeed: CGFloat
        switch level {
        case .green:
            swayAmp = 0.032
            swaySpeed = 1.65
        case .yellow:
            swayAmp = 0.045
            swaySpeed = 2.25
        case .red:
            swayAmp = 0.062
            swaySpeed = 3.10
        }
        let windWave: CGFloat = sin(phaseTime * swaySpeed) * 0.78 + sin(phaseTime * swaySpeed * 1.63 + 1.1) * 0.22
        let swayShear: CGFloat = windWave * swayAmp
        let breathScaleY: CGFloat = 1.0 + sin(phaseTime * 2.1 + 0.6) * (level == .red ? 0.016 : 0.010)

        var drawnW: CGFloat = goalHeight * 0.9036
        let drawnH: CGFloat = goalHeight
        if let cg = goalSprite {
            let aspect = CGFloat(cg.width) / max(1.0, CGFloat(cg.height))
            drawnW = drawnH * aspect
        }

        // 将贴图归一化锚点（Cocoa 左下原点）精准映射到切变+呼吸后的实时画布坐标
        let mapAnchor: (CGFloat, CGFloat) -> CGPoint = { nx, ny in
            let lx: CGFloat = (nx - 0.5) * drawnW
            let ly: CGFloat = ny * drawnH * breathScaleY
            return CGPoint(x: lotusX + lx + swayShear * ly, y: lotusBaseY + ly)
        }

        // 1. 浮叶荷塘底座碧青同心涟漪（绿灯清波 / 黄灯暖金 / 红灯粉金盛放）
        let rippleHex: String
        switch level {
        case .green:  rippleHex = "#4DD0E1"
        case .yellow: rippleHex = "#FFD54F"
        case .red:    rippleHex = "#FF85A2"
        }
        for rIdx in 0..<2 {
            let rp = (phaseTime * 0.68 + CGFloat(rIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let rAlpha = (1.0 - rp) * (level == .green ? 0.38 : 0.58)
            let rx = 21.0 + rp * 12.0
            let ry = 2.2 + rp * 1.6
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(rippleHex, alpha: rAlpha).cgColor)
            ctx.setLineWidth(1.05)
            ctx.strokeEllipse(in: CGRect(x: lotusX - rx, y: baseY + 0.5 - ry, width: rx * 2, height: ry * 2))
            ctx.restoreGState()
        }

        // 2. 最高盛开粉红主荷花花蕊背后柔光晕（实时跟随摇曳）
        let mainStamen = mapAnchor(0.6531, 0.8382)
        let glowColor: NSColor
        switch level {
        case .green:  glowColor = NSColor.fromHex("#80F4E8", alpha: 0.16 + 0.10 * pulse)
        case .yellow: glowColor = NSColor.fromHex("#FFE082", alpha: 0.25 + 0.18 * pulse)
        case .red:    glowColor = NSColor.fromHex("#FF85A2", alpha: 0.34 + 0.24 * pulse)
        }
        let glowR: CGFloat = (level == .red ? 15.0 : 12.0) + pulse * 2.4
        ctx.saveGState()
        ctx.setFillColor(glowColor.cgColor)
        ctx.fillEllipse(in: CGRect(x: mainStamen.x - glowR, y: mainStamen.y - glowR * 0.85, width: glowR * 2, height: glowR * 1.7))
        ctx.restoreGState()

        // 3. 高挑错落荷花丛主贴图（底边水面锚定水平切变 + 轻量呼吸舒展）
        if let cg = goalSprite {
            ctx.saveGState()
            ctx.translateBy(x: lotusX, y: lotusBaseY)
            ctx.concatenate(CGAffineTransform(a: 1.0, b: 0.0, c: swayShear, d: breathScaleY, tx: 0.0, ty: 0.0))
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -drawnW * 0.5, y: 0.0, width: drawnW, height: drawnH))
            ctx.restoreGState()
        }

        // 4. 5 处实测归一化锚点微闪（三阶梯荷花 + 两片立叶晶莹露珠，严丝合缝跟随切变）
        let sparkSpots: [(CGFloat, CGFloat, CGFloat, String, CGFloat)] = [
            (0.6531, 0.8382, 0.4, "#FFF59D", 1.12), // 最高盛开主荷花金色花蕊
            (0.2629, 0.6485, 1.6, "#FFE0EB", 0.92), // 左侧中位半开荷花花心
            (0.8239, 0.5735, 2.8, "#FFE0EB", 0.86), // 右侧低位含苞荷花尖端
            (0.3750, 0.4404, 4.0, "#E0FFFF", 0.96), // 左侧波浪立叶晶莹露珠
            (0.6572, 0.2645, 5.2, "#E0FFFF", 0.98), // 中右卷边立叶大露珠
        ]
        for (nx, ny, offset, hex, weight) in sparkSpots {
            let tw = max(0.0, sin(phaseTime * 4.0 + offset))
            if tw < 0.24 { continue }
            let pt = mapAnchor(nx, ny)
            let sr: CGFloat = (1.35 + 1.35 * tw) * weight * (level == .green ? 0.90 : 1.14)
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex(hex, alpha: 0.88 * tw).cgColor)
            drawStar4(ctx: ctx, cx: pt.x, cy: pt.y, r: sr)
            ctx.restoreGState()
        }

        // 5. 3 颗自最高主荷花花蕊袅袅升起的淡金花粉微粒
        for pIdx in 0..<3 {
            let age = (phaseTime * 0.42 + CGFloat(pIdx) * 0.333).truncatingRemainder(dividingBy: 1.0)
            let fade = sin(age * .pi) * (level == .green ? 0.56 : 0.80)
            if fade < 0.05 { continue }
            let driftX = sin(phaseTime * 2.1 + CGFloat(pIdx) * 2.2) * 3.6 + swayShear * 10.0 * age
            let px = mainStamen.x + (CGFloat(pIdx) - 1.0) * 3.0 + driftX
            let py = mainStamen.y + 1.5 + age * 10.5
            let pr: CGFloat = 1.0 + 0.4 * (1.0 - age)
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex("#FFF59D", alpha: fade).cgColor)
            ctx.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
            ctx.restoreGState()
        }

        // 6. 两只绕荷塘轻盈飞舞的常驻暖金小萤火虫
        for fIdx in 0..<2 {
            let ang = phaseTime * (1.55 + CGFloat(fIdx) * 0.42) + CGFloat(fIdx) * .pi
            let fx = lotusX + cos(ang) * (drawnW * 0.52)
            let fy = lotusBaseY + drawnH * (0.56 + 0.22 * CGFloat(fIdx)) + sin(ang * 2.0) * 3.8
            let glow = 0.55 + 0.45 * sin(phaseTime * 6.5 + CGFloat(fIdx) * 2.4)
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex("#FFF176", alpha: 0.38 * glow).cgColor)
            ctx.fillEllipse(in: CGRect(x: fx - 3.4, y: fy - 3.4, width: 6.8, height: 6.8))
            ctx.setFillColor(NSColor.fromHex("#FFFDE7", alpha: 0.95 * glow).cgColor)
            ctx.fillEllipse(in: CGRect(x: fx - 1.25, y: fy - 1.25, width: 2.5, height: 2.5))
            ctx.restoreGState()
        }
    }

    // MARK: - 05_summer_dragonfly: 100% 满格特效（蜻蜓点荷尖 · 粉瓣旋落、露珠跃动与萤火绽放）

    static func drawLotusPondCelebration(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        let lotusX: CGFloat = goalX - 6.0
        let lotusPal: [NSColor] = [
            NSColor.fromHex("#FF85A2"),
            NSColor.fromHex("#FFB7CE"),
            NSColor.fromHex("#4FC3F7"),
            NSColor.fromHex("#69F0AE"),
            NSColor.fromHex("#FFF176"),
        ]

        // 1. 适配 49pt 高挑荷花丛上方的三色荷花星爆礼花
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (lotusX + 6.0,  baseY + 48.0, 0.00, 21.0, lotusPal),
            (runnerX + 8.0, baseY + 40.0, 0.24, 19.0, lotusPal),
            (lotusX - 18.0, baseY + 50.0, 0.50, 18.0, lotusPal),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.55)

        // 2. 蜻蜓轻点荷塘激起的 3 层扩散碧青/粉白水波环
        for i in 0..<3 {
            let p = (celebrationTime * 0.95 + CGFloat(i) * 0.333).truncatingRemainder(dividingBy: 1.0)
            let fade = (1.0 - p) * 0.72
            let rx = 20.0 + p * 36.0
            let ry = 2.5 + p * 4.8
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(i == 1 ? "#FFB7CE" : "#80F4E8", alpha: fade).cgColor)
            ctx.setLineWidth(1.5 - p * 0.8)
            ctx.strokeEllipse(in: CGRect(x: lotusX - rx, y: baseY + 1.5 - ry, width: rx * 2, height: ry * 2))
            ctx.restoreGState()
        }

        // 3. 10 颗晶莹水光露珠从荷叶丛四周抛物线跃起
        let dropLoop: CGFloat = 1.65
        for i in 0..<10 {
            let t = (celebrationTime + CGFloat(i) * 0.165).truncatingRemainder(dividingBy: dropLoop) / dropLoop
            let ang = -0.35 + CGFloat(i) * 0.39
            let speed: CGFloat = 22.0 + CGFloat(i % 3) * 9.0
            let dx = cos(ang) * speed * t * (i % 2 == 0 ? 1.0 : -1.0)
            let dy = (32.0 + CGFloat(i % 4) * 6.0) * t - 30.0 * t * t
            let px = lotusX + dx * 0.86
            let py = baseY + 18.0 + dy
            let fade = sin(t * .pi)
            if fade < 0.05 { continue }
            let tint = (i % 3 == 0) ? NSColor.fromHex("#FFB7CE") : NSColor.fromHex("#80F4E8")
            drawDewdrop(ctx: ctx, cx: px, cy: py, r: 2.1 + CGFloat(i % 2) * 0.75, tint: tint, alpha: fade * 0.92)
        }

        // 4. 7 片粉嫩荷花花瓣自荷花丛轻盈旋落
        for i in 0..<7 {
            let seed = CGFloat(i) * 1.93
            let p = (celebrationTime * 0.58 + CGFloat(i) / 7.0).truncatingRemainder(dividingBy: 1.0)
            let fade = sin(p * .pi) * 0.90
            if fade < 0.05 { continue }
            let px = lotusX - 16.0 + CGFloat(i % 4) * 11.5 + sin(p * 5.2 + seed) * 7.5
            let py = baseY + 50.0 - p * 39.0 + cos(p * 3.8 + seed) * 2.5
            let rot = p * 3.8 + seed
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.rotate(by: rot)
            ctx.setFillColor(NSColor.fromHex(i % 2 == 0 ? "#FF85A2" : "#FFC2D4", alpha: fade).cgColor)
            ctx.fillEllipse(in: CGRect(x: -3.2, y: -1.5, width: 6.4, height: 3.0))
            ctx.restoreGState()
        }

        // 5. 12 只暖金夏夜萤火虫绕荷塘轻盈升腾群舞
        for i in 0..<12 {
            let seed = CGFloat(i) * 1.71
            let p = (celebrationTime * 0.55 + CGFloat(i) / 12.0).truncatingRemainder(dividingBy: 1.0)
            let fx = lotusX + sin(seed * 2.1 + phaseTime * 2.2) * 34.0 + (CGFloat(i % 5) - 2.0) * 6.5
            let fy = baseY + 8.0 + p * 54.0 + cos(phaseTime * 3.5 + seed) * 3.0
            let twinkle = 0.55 + 0.45 * sin(phaseTime * 9.5 + seed * 3.0)
            let alpha = sin(p * .pi) * twinkle
            if alpha < 0.05 { continue }
            let glowR: CGFloat = 4.0 + 1.8 * twinkle
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex("#FFF176", alpha: alpha * 0.42).cgColor)
            ctx.fillEllipse(in: CGRect(x: fx - glowR, y: fy - glowR, width: glowR * 2, height: glowR * 2))
            ctx.setFillColor(NSColor.fromHex("#FFFDE7", alpha: alpha).cgColor)
            ctx.fillEllipse(in: CGRect(x: fx - 1.45, y: fy - 1.45, width: 2.9, height: 2.9))
            ctx.restoreGState()
        }
    }

    // MARK: - Private Helper

    private static func drawDewdrop(
        ctx: CGContext,
        cx: CGFloat,
        cy: CGFloat,
        r: CGFloat,
        tint: NSColor,
        alpha: CGFloat
    ) {
        ctx.saveGState()
        // 外圈清透水珠填充
        ctx.setFillColor(tint.withAlphaComponent(alpha * 0.72).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        // 纤细深青描边确保浅色底同样清晰
        ctx.setStrokeColor(NSColor.fromHex("#00838F", alpha: alpha * 0.55).cgColor)
        ctx.setLineWidth(0.65)
        ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        // 左上晶莹白点高光
        let hr = max(0.65, r * 0.36)
        ctx.setFillColor(NSColor.white.withAlphaComponent(alpha * 0.95).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - r * 0.35 - hr * 0.5, y: cy + r * 0.25 - hr * 0.5, width: hr * 1.4, height: hr * 1.4))
        ctx.restoreGState()
    }
}
