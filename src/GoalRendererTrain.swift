import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 08_steam_train: 精确归一化锚点（646x240 sprite.png & 247x280 goal.png, Cocoa 左下原点）

    private struct TrainWheelSpec {
        let nx: CGFloat
        let ny: CGFloat
        let rOuterFrac: CGFloat
        let spokeCount: Int
        let phaseOffset: CGFloat
    }

    private static let trainWheels: [TrainWheelSpec] = [
        TrainWheelSpec(nx: 0.12403, ny: 0.12601, rOuterFrac: 0.12424, spokeCount: 5, phaseOffset: 0.42), // coach_L
        TrainWheelSpec(nx: 0.31579, ny: 0.12652, rOuterFrac: 0.12449, spokeCount: 5, phaseOffset: 1.15), // coach_R
        TrainWheelSpec(nx: 0.59002, ny: 0.15934, rOuterFrac: 0.15657, spokeCount: 6, phaseOffset: 0.00), // drive_L
        TrainWheelSpec(nx: 0.71864, ny: 0.16010, rOuterFrac: 0.15707, spokeCount: 6, phaseOffset: 0.00), // drive_R
        TrainWheelSpec(nx: 0.89089, ny: 0.09823, rOuterFrac: 0.09495, spokeCount: 5, phaseOffset: 0.78), // front_S
    ]

    private static let driveRefRadiusFrac: CGFloat = 0.15707
    private static let trainChimneyAnchor = CGPoint(x: 0.84107, y: 1.00000)
    private static let trainHeadlightAnchor = CGPoint(x: 0.91585, y: 0.74823)
    private static let trainPistonAnchor = CGPoint(x: 0.80120, y: 0.18182)

    /// 驱动轮顺时针基准转角（负角 = Cocoa 坐标系下向右行驶顺时针滚动）
    private static func trainDriveAngle(tailPhase: CGFloat) -> CGFloat {
        return -tailPhase * 0.48
    }

    // MARK: - 08_steam_train: 底层 5 轮等线速滚动辐条 + 贴地铁轨枕木光痕

    static func drawTrainWheelsUnderlay(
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
        // 1. 车底铁轨暖铜微光 + 枕木轻掠线（与暖铜->琥珀金->翡翠绿铁轨进度条色调统一）
        let railGlowCenterX = x + w * 0.52
        let railGlowCenterY = baseY + 1.8
        ctx.saveGState()
        let glowComps: [CGFloat] = [
            0.96, 0.73, 0.26, 0.22 + 0.12 * swimEnergy,
            0.83, 0.52, 0.29, 0.0,
        ]
        if let g = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: glowComps,
            locations: [0, 1],
            count: 2
        ) {
            ctx.translateBy(x: railGlowCenterX, y: railGlowCenterY)
            ctx.scaleBy(x: 2.35, y: 0.24)
            ctx.drawRadialGradient(
                g,
                startCenter: .zero,
                startRadius: 1.0,
                endCenter: .zero,
                endRadius: w * 0.26,
                options: []
            )
        }
        ctx.restoreGState()

        // 铁轨枕木向后轻掠短痕（增强铁轨飞驰行进感）
        let tieCount = 6
        let tieSpeed: CGFloat = 2.6 + 1.8 * swimEnergy
        ctx.saveGState()
        ctx.setLineCap(.round)
        for i in 0..<tieCount {
            let t = (phaseTime * tieSpeed + CGFloat(i) / CGFloat(tieCount)).truncatingRemainder(dividingBy: 1.0)
            let tx = x + w * 0.96 - t * (w * 0.98)
            let fade = sin(t * .pi)
            let alpha = fade * (0.28 + 0.24 * swimEnergy)
            if alpha < 0.04 { continue }
            ctx.setStrokeColor(NSColor.fromHex("#F4B942", alpha: alpha).cgColor)
            ctx.setLineWidth(1.1)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: tx, y: baseY + 0.6))
            ctx.addLine(to: CGPoint(x: tx - 4.2, y: baseY + 0.6))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // 2. 5 个车轮底层等线速顺时针滚转辐条（ω ∝ 1/r，严格锁定在主角局部旋转坐标系中）
        let baseDriveAngle = trainDriveAngle(tailPhase: tailPhase)
        let darkOutline = NSColor.fromHex("#472514").cgColor
        let brassCore = NSColor.fromHex("#EBC06D").cgColor
        let hubBright = NSColor.fromHex("#FBE09B").cgColor
        let cavityBack = NSColor(calibratedRed: 0.19, green: 0.11, blue: 0.08, alpha: 0.26).cgColor

        ctx.saveGState()
        ctx.translateBy(x: x + w * 0.5, y: y + h * 0.5)
        ctx.rotate(by: tiltDeg * .pi / 180.0)

        for spec in trainWheels {
            let wx = (spec.nx - 0.5) * w
            let wy = (spec.ny - 0.5) * h
            let rOuter = spec.rOuterFrac * h
            let rSpoke = rOuter * 0.80
            let rCavity = rOuter * 0.82
            let rHub = max(1.15, rOuter * 0.27)
            let ang = baseDriveAngle * (driveRefRadiusFrac / spec.rOuterFrac) + spec.phaseOffset

            ctx.saveGState()
            ctx.translateBy(x: wx, y: wy)

            // 轮腔极淡暖暗底色，避免浅色壁纸下挖空轮圈发虚
            ctx.setFillColor(cavityBack)
            ctx.fillEllipse(in: CGRect(x: -rCavity, y: -rCavity, width: rCavity * 2, height: rCavity * 2))

            ctx.rotate(by: ang)
            ctx.setLineCap(.round)

            let outerLW = max(1.15, rOuter * 0.25)
            let innerLW = max(0.58, rOuter * 0.13)

            // 辐条深棕描边层
            ctx.setStrokeColor(darkOutline)
            ctx.setLineWidth(outerLW)
            ctx.beginPath()
            for k in 0..<spec.spokeCount {
                let a = CGFloat(k) * (2.0 * .pi / CGFloat(spec.spokeCount))
                ctx.move(to: .zero)
                ctx.addLine(to: CGPoint(x: cos(a) * rSpoke, y: sin(a) * rSpoke))
            }
            ctx.strokePath()

            // 辐条暖铜金内芯层
            ctx.setStrokeColor(brassCore)
            ctx.setLineWidth(innerLW)
            ctx.beginPath()
            for k in 0..<spec.spokeCount {
                let a = CGFloat(k) * (2.0 * .pi / CGFloat(spec.spokeCount))
                ctx.move(to: .zero)
                ctx.addLine(to: CGPoint(x: cos(a) * rSpoke, y: sin(a) * rSpoke))
            }
            ctx.strokePath()

            // 亮铜轮心圆帽
            ctx.setFillColor(darkOutline)
            ctx.fillEllipse(in: CGRect(x: -rHub, y: -rHub, width: rHub * 2, height: rHub * 2))
            let rHubInner = rHub * 0.62
            ctx.setFillColor(hubBright)
            ctx.fillEllipse(in: CGRect(x: -rHubInner, y: -rHubInner, width: rHubInner * 2, height: rHubInner * 2))

            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    // MARK: - 08_steam_train: 前景动态金属连杆 + 前大灯暖金光锥 + 烟囱节奏彩虹蒸汽云

    static func drawTrainOverlay(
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
        let driveAng = trainDriveAngle(tailPhase: tailPhase)
        let tiltRad = tiltDeg * .pi / 180.0
        let cx = x + w * 0.5
        let cy = y + h * 0.5

        // 1. 车身局部旋转坐标系：双驱动轮同步曲柄连杆 + 前大灯暖金柔光锥
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: tiltRad)

        // 1A. 两大驱动轮同步偏心曲柄连杆 + 汽缸活塞往复主连杆
        let driveL = trainWheels[2]
        let driveR = trainWheels[3]
        let pL = CGPoint(x: (driveL.nx - 0.5) * w, y: (driveL.ny - 0.5) * h)
        let pR = CGPoint(x: (driveR.nx - 0.5) * w, y: (driveR.ny - 0.5) * h)
        let rCrank = driveR.rOuterFrac * h * 0.44
        let crankDx = cos(driveAng) * rCrank
        let crankDy = sin(driveAng) * rCrank
        let pinL = CGPoint(x: pL.x + crankDx, y: pL.y + crankDy)
        let pinR = CGPoint(x: pR.x + crankDx, y: pR.y + crankDy)

        let pistonBase = CGPoint(x: (trainPistonAnchor.x - 0.5) * w, y: (trainPistonAnchor.y - 0.5) * h)
        let pistonSlide = CGPoint(x: pistonBase.x + crankDx * 0.32, y: pistonBase.y)

        drawMetallicRod(ctx: ctx, from: pinR, to: pistonSlide, width: max(1.4, h * 0.042))
        drawMetallicRod(ctx: ctx, from: pinL, to: pinR, width: max(1.55, h * 0.048))

        // 曲柄铆钉（铜金高光圆帽）
        let rivetR = max(1.15, h * 0.036)
        for pin in [pinL, pinR] {
            ctx.setFillColor(NSColor.fromHex("#3F2112").cgColor)
            ctx.fillEllipse(in: CGRect(x: pin.x - rivetR, y: pin.y - rivetR, width: rivetR * 2, height: rivetR * 2))
            let ir = rivetR * 0.62
            ctx.setFillColor(NSColor.fromHex("#F9DC92").cgColor)
            ctx.fillEllipse(in: CGRect(x: pin.x - ir, y: pin.y - ir, width: ir * 2, height: ir * 2))
        }

        // 1B. 前大灯暖金柔光锥 + 呼吸星点
        let hl = CGPoint(x: (trainHeadlightAnchor.x - 0.5) * w, y: (trainHeadlightAnchor.y - 0.5) * h)
        let beamScale = h / 38.0
        let beamPulse = 0.84 + 0.16 * sin(phaseTime * 5.2)
        let beamLen: CGFloat = (17.0 + 4.0 * swimEnergy) * beamScale
        ctx.saveGState()
        let cone = CGMutablePath()
        cone.move(to: CGPoint(x: hl.x + 0.5, y: hl.y + 1.0 * beamScale))
        cone.addLine(to: CGPoint(x: hl.x + beamLen, y: hl.y + 4.2 * beamScale))
        cone.addLine(to: CGPoint(x: hl.x + beamLen, y: hl.y - 5.0 * beamScale))
        cone.addLine(to: CGPoint(x: hl.x + 0.5, y: hl.y - 1.2 * beamScale))
        cone.closeSubpath()
        ctx.addPath(cone)
        ctx.clip()
        if let beamGrad = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                1.00, 0.93, 0.64, 0.42 * beamPulse,
                1.00, 0.85, 0.45, 0.0,
            ],
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawLinearGradient(
                beamGrad,
                start: CGPoint(x: hl.x, y: hl.y),
                end: CGPoint(x: hl.x + beamLen, y: hl.y - 0.4),
                options: []
            )
        }
        ctx.restoreGState()

        // 灯面中心柔和暖白光点
        let lampR: CGFloat = 2.0 + 0.4 * beamPulse
        if let lampGrad = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                1.00, 0.98, 0.86, 0.78 * beamPulse,
                1.00, 0.86, 0.48, 0.0,
            ],
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawRadialGradient(
                lampGrad,
                startCenter: hl,
                startRadius: 0.3,
                endCenter: hl,
                endRadius: lampR * 2.1,
                options: []
            )
        }
        ctx.restoreGState()

        // 2. 世界坐标系：烟囱顶口按轮转“哐哧哐哧”节奏喷吐蓬松奶油/淡彩彩虹小蒸汽云团
        let localChimneyX = (trainChimneyAnchor.x - 0.5) * w
        let localChimneyY = (trainChimneyAnchor.y - 0.5) * h
        let chimneyX = cx + localChimneyX * cos(tiltRad) - localChimneyY * sin(tiltRad)
        let chimneyY = cy + localChimneyX * sin(tiltRad) + localChimneyY * cos(tiltRad)

        let puffTintHexes = ["#FFF8E7", "#FFD0C2", "#FFE69B", "#B8E8D8", "#C2E0FF"]
        let puffCount = 5
        // 与驱动轮转角同步节律：每转半圈“哐哧”呼出 1 股蒸汽团
        let chugPhase = abs(driveAng) / .pi
        for i in 0..<puffCount {
            let raw = (chugPhase * 0.45 + CGFloat(i) / CGFloat(puffCount)).truncatingRemainder(dividingBy: 1.0)
            let t = raw
            let fadeIn = min(1.0, t / 0.14)
            let fadeOut = max(0.0, 1.0 - max(0.0, (t - 0.48) / 0.52))
            let alpha = fadeIn * fadeOut * (0.78 + 0.14 * swimEnergy)
            if alpha < 0.04 { continue }

            let rise = t * (16.5 + 4.5 * swimEnergy)
            let driftBack = pow(t, 1.15) * (24.0 + 13.0 * swimEnergy)
            let swayY = sin(phaseTime * 3.8 + CGFloat(i) * 1.7) * (1.2 * t)
            let px = chimneyX - driftBack
            let py = chimneyY + 1.2 + rise + swayY
            let baseR = (2.0 + t * 3.6) * (h / 38.0)
            let tint = NSColor.fromHex(puffTintHexes[i % puffTintHexes.count])

            drawSteamPuff(ctx: ctx, cx: px, cy: py, r: baseR, tint: tint, alpha: alpha)
        }
    }

    private static func drawMetallicRod(ctx: CGContext, from p0: CGPoint, to p1: CGPoint, width: CGFloat) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        // 外描边深棕
        ctx.setStrokeColor(NSColor.fromHex("#422516", alpha: 0.96).cgColor)
        ctx.setLineWidth(width + 1.05)
        ctx.beginPath()
        ctx.move(to: p0)
        ctx.addLine(to: p1)
        ctx.strokePath()

        // 金属铜银主体
        ctx.setStrokeColor(NSColor.fromHex("#E2CCA5", alpha: 0.98).cgColor)
        ctx.setLineWidth(width)
        ctx.beginPath()
        ctx.move(to: p0)
        ctx.addLine(to: p1)
        ctx.strokePath()

        // 细高光脊线
        ctx.setStrokeColor(NSColor.fromHex("#FFF6E0", alpha: 0.80).cgColor)
        ctx.setLineWidth(max(0.45, width * 0.34))
        ctx.beginPath()
        ctx.move(to: CGPoint(x: p0.x, y: p0.y + 0.25))
        ctx.addLine(to: CGPoint(x: p1.x, y: p1.y + 0.25))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawSteamPuff(ctx: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, tint: NSColor, alpha: CGFloat) {
        ctx.saveGState()
        // 三瓣柔和云团叠加（先淡暖灰轮廓确保浅色壁纸清晰，再填奶油淡彩与亮白高光）
        let lobes: [(CGFloat, CGFloat, CGFloat)] = [
            (-r * 0.50, -r * 0.14, r * 0.72),
            ( r * 0.46, -r * 0.10, r * 0.68),
            ( 0.0,       r * 0.14, r * 0.88),
        ]
        ctx.setFillColor(NSColor(calibratedRed: 0.56, green: 0.46, blue: 0.38, alpha: alpha * 0.22).cgColor)
        for (ox, oy, lr) in lobes {
            let er = lr + 0.55
            ctx.fillEllipse(in: CGRect(x: cx + ox - er, y: cy + oy - er, width: er * 2, height: er * 2))
        }
        ctx.setFillColor(tint.withAlphaComponent(alpha * 0.92).cgColor)
        for (ox, oy, lr) in lobes {
            ctx.fillEllipse(in: CGRect(x: cx + ox - lr, y: cy + oy - lr, width: lr * 2, height: lr * 2))
        }
        let hiR = r * 0.44
        ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: alpha * 0.72).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - hiR * 0.7, y: cy + r * 0.08 - hiR * 0.5, width: hiR * 1.8, height: hiR * 1.4))
        ctx.restoreGState()
    }

    // MARK: - 08_steam_train: 铁轨暖金星火 + 车尾淡彩彩虹气流轻云尾迹

    static func drawTrainTrail(
        ctx: CGContext,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        let trailLen = min(108.0, max(18.0, sleighLeft - trackX0 + 12.0))

        // 1. 两缕车尾贴轨暖铜/翡翠微气流丝带
        let ribbonHexes = ["#F4B942", "#47B881"]
        for idx in 0..<2 {
            let phase = (phaseTime * 2.1 + CGFloat(idx) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let wxEnd = sleighLeft + 6.0 - phase * min(46.0, trailLen * 0.55)
            let wxStart = max(trackX0, wxEnd - 17.0)
            if wxEnd - wxStart > 4.0 {
                let wy = baseY + (idx == 0 ? 5.0 : 12.5) + sin(phaseTime * 4.0 + CGFloat(idx) * 2.0) * 1.5
                let wAlpha = sin(phase * .pi) * 0.42
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex(ribbonHexes[idx], alpha: wAlpha).cgColor)
                ctx.setLineWidth(idx == 0 ? 1.15 : 0.90)
                ctx.setLineCap(.round)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: wxStart, y: wy))
                ctx.addQuadCurve(
                    to: CGPoint(x: wxEnd, y: wy + 0.5),
                    control: CGPoint(x: (wxStart + wxEnd) * 0.5, y: wy + (idx == 0 ? -1.4 : 2.0))
                )
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 2. 12 枚彩虹柔云泡与暖金铁轨星火混合尾迹
        let palette: [NSColor] = trailColors.isEmpty
            ? [
                NSColor.fromHex("#FFF8E7"),
                NSColor.fromHex("#FF9E80"),
                NSColor.fromHex("#FFD54F"),
                NSColor.fromHex("#80CBC4"),
                NSColor.fromHex("#90CAF9"),
            ]
            : trailColors

        let count = 12
        for k in 0..<count {
            let frac = (CGFloat(k) + (phaseTime * 1.85).truncatingRemainder(dividingBy: 1.0)) / CGFloat(count)
            let sx = sleighLeft + 4.0 - frac * trailLen
            if sx < trackX0 { continue }
            let fade = max(0.0, 1.0 - frac)
            let col = palette[k % palette.count]

            if k % 3 == 0 {
                // 贴轨暖金小星火
                let sy = baseY + 2.2 + abs(sin(phaseTime * 6.0 + CGFloat(k) * 1.7)) * 3.8 * (1.0 - frac * 0.5)
                ctx.saveGState()
                ctx.setFillColor(NSColor.fromHex("#FFD54F", alpha: 0.92 * fade).cgColor)
                drawStar4(ctx: ctx, cx: sx, cy: sy, r: 1.5 + 1.3 * fade)
                ctx.restoreGState()
            } else {
                // 车尾轻飘淡彩小云泡/彩虹星尘
                let driftY = 12.0 + 7.5 * sin(CGFloat(k) * 1.9) + sin(phaseTime * 3.2 + CGFloat(k)) * 3.2
                let sy = max(baseY + 4.5, baseY + driftY)
                if k % 3 == 1 {
                    drawSteamPuff(ctx: ctx, cx: sx, cy: sy, r: 1.6 + 1.5 * fade, tint: col, alpha: 0.72 * fade)
                } else {
                    let r = 1.2 + 1.0 * fade
                    ctx.saveGState()
                    ctx.setFillColor(col.withAlphaComponent(0.88 * fade).cgColor)
                    ctx.fillEllipse(in: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2))
                    ctx.restoreGState()
                }
            }
        }
    }

    // MARK: - 08_steam_train: 复古铁路站台终点（三色信号灯严格联动 + 售票窗暖灯呼吸 + 走针时钟）

    static func drawTrainStationGoal(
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
            return 0.8821
        }()
        let w = min(56.0, h * aspect)
        let drawH = w / aspect
        let scale = drawH / 46.0
        let stationX = centerX - 5.5
        let stationBaseY = baseY - 1.5

        // 精确归一化灯位与建筑锚点（247x280 goal.png, Cocoa 左下原点）
        let activeLamp: (nx: CGFloat, ny: CGFloat, rFrac: CGFloat, coreHex: String, haloRGB: (CGFloat, CGFloat, CGFloat))
        switch level {
        case .red:
            activeLamp = (0.15487, 0.92094, 0.04820, "#FF3B30", (1.00, 0.24, 0.20))
        case .yellow:
            activeLamp = (0.15565, 0.79542, 0.05236, "#FFD026", (1.00, 0.82, 0.16))
        case .green:
            activeLamp = (0.15802, 0.68794, 0.04611, "#2EE66B", (0.20, 0.92, 0.45))
        }

        let lampX = stationX + (activeLamp.nx - 0.5) * w
        let lampY = stationBaseY + activeLamp.ny * drawH
        let lampR = max(2.4, activeLamp.rFrac * drawH * 1.08)

        ctx.saveGState()

        // 1. 底层信号灯外溢柔和氛围光（红灯强脉动、黄灯中度呼吸、绿灯清透常亮）
        let pulse: CGFloat = level == .red ? (0.72 + 0.28 * sin(phaseTime * 7.2))
            : (level == .yellow ? (0.84 + 0.16 * sin(phaseTime * 4.0)) : (0.90 + 0.10 * sin(phaseTime * 2.4)))
        let backHaloR: CGFloat = level == .red ? (17.5 + 2.8 * pulse) : (level == .yellow ? (13.8 * scale / 1.26) : (11.2 * scale / 1.26))
        let backHaloAlpha: CGFloat = (level == .red ? 0.68 : (level == .yellow ? 0.48 : 0.36)) * pulse
        if let g = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                activeLamp.haloRGB.0, activeLamp.haloRGB.1, activeLamp.haloRGB.2, backHaloAlpha,
                activeLamp.haloRGB.0, activeLamp.haloRGB.1, activeLamp.haloRGB.2, 0.0,
            ],
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawRadialGradient(
                g,
                startCenter: CGPoint(x: lampX, y: lampY),
                startRadius: 1.0,
                endCenter: CGPoint(x: lampX, y: lampY),
                endRadius: backHaloR,
                options: []
            )
        }

        // 2. 稳重复古站台与信号灯柱主体贴图
        ctx.saveGState()
        ctx.translateBy(x: stationX, y: stationBaseY)
        if let cg = goalSprite {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: 0, width: w, height: drawH))
        } else {
            ctx.setFillColor(NSColor.fromHex("#C88A4B").cgColor)
            ctx.fill(CGRect(x: -w * 0.35, y: 0, width: w * 0.7, height: drawH * 0.7))
        }

        // 3. 售票窗暖吊灯微呼吸柔光（锚点 0.56243, 0.41215）
        let winX = (0.56243 - 0.5) * w
        let winY = 0.41215 * drawH
        let warmBreath = 0.80 + 0.20 * sin(phaseTime * 2.6)
        if let wg = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                1.00, 0.90, 0.56, 0.46 * warmBreath,
                1.00, 0.72, 0.26, 0.0,
            ],
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawRadialGradient(
                wg,
                startCenter: CGPoint(x: winX, y: winY),
                startRadius: 0.4,
                endCenter: CGPoint(x: winX, y: winY),
                endRadius: 6.2 * scale,
                options: []
            )
        }

        // 4. 站台小钟轻走时针与分针（锚点 0.55918, 0.62398）
        let clkX = (0.55918 - 0.5) * w
        let clkY = 0.62398 * drawH
        let minuteAng = .pi * 0.5 - phaseTime * 0.65
        let hourAng = .pi * 0.5 - phaseTime * 0.08 - 1.1
        ctx.saveGState()
        ctx.setStrokeColor(NSColor.fromHex("#4A2C1A", alpha: 0.82).cgColor)
        ctx.setLineCap(.round)
        ctx.setLineWidth(0.75 * scale)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: clkX, y: clkY))
        ctx.addLine(to: CGPoint(x: clkX + cos(minuteAng) * 2.25 * scale, y: clkY + sin(minuteAng) * 2.25 * scale))
        ctx.strokePath()
        ctx.setLineWidth(0.95 * scale)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: clkX, y: clkY))
        ctx.addLine(to: CGPoint(x: clkX + cos(hourAng) * 1.45 * scale, y: clkY + sin(hourAng) * 1.45 * scale))
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()

        // 5. 前景严格点亮当前状态的真实铁路玻璃信号灯（未亮两灯保持原图暗灰熄灭灯罩）
        ctx.saveGState()
        // 外溢前景微灯晕
        let fgHaloR = lampR * (level == .red ? (3.2 + 0.7 * pulse) : 2.5)
        if let fgGrad = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                activeLamp.haloRGB.0, activeLamp.haloRGB.1, activeLamp.haloRGB.2, 0.58 * pulse,
                activeLamp.haloRGB.0, activeLamp.haloRGB.1, activeLamp.haloRGB.2, 0.0,
            ],
            locations: [0, 1],
            count: 2
        ) {
            ctx.drawRadialGradient(
                fgGrad,
                startCenter: CGPoint(x: lampX, y: lampY),
                startRadius: lampR * 0.4,
                endCenter: CGPoint(x: lampX, y: lampY),
                endRadius: fgHaloR,
                options: []
            )
        }

        // 饱和玻璃灯芯圆片
        ctx.setFillColor(NSColor.fromHex(activeLamp.coreHex, alpha: 0.96).cgColor)
        ctx.fillEllipse(in: CGRect(x: lampX - lampR, y: lampY - lampR, width: lampR * 2, height: lampR * 2))

        // 内部发亮中心
        let innerR = lampR * 0.56
        ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: 0.58 * pulse).cgColor)
        ctx.fillEllipse(in: CGRect(x: lampX - innerR, y: lampY - innerR, width: innerR * 2, height: innerR * 2))

        // 左上角玻璃反光点
        let specR = max(0.55, lampR * 0.28)
        ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: 0.92).cgColor)
        ctx.fillEllipse(in: CGRect(x: lampX - lampR * 0.42 - specR, y: lampY + lampR * 0.34 - specR, width: specR * 2, height: specR * 2))

        // 红灯时叠加脉动警戒外扩光圈
        if level == .red {
            let ringP = (phaseTime * 1.45).truncatingRemainder(dividingBy: 1.0)
            let ringR = lampR * 1.2 + ringP * 11.5
            let ringA = (1.0 - ringP) * 0.72
            ctx.setStrokeColor(NSColor.fromHex("#FF453A", alpha: ringA).cgColor)
            ctx.setLineWidth(1.35)
            ctx.strokeEllipse(in: CGRect(x: lampX - ringR, y: lampY - ringR, width: ringR * 2, height: ringR * 2))
        }
        ctx.restoreGState()

        ctx.restoreGState()
    }

    // MARK: - 08_steam_train: 100% 满格到站彩虹蒸汽烟圈喷涌 + 暖金彩虹星爆礼花

    static func drawTrainCelebration(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        // 1. 三簇暖金与彩虹星爆礼花
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (goalX - 6.0,   baseY + 52.0, 0.00, 23.0, [NSColor.fromHex("#FFD54F"), NSColor.fromHex("#FF8A65"), NSColor.fromHex("#47B881")]),
            (goalX - 60.0,  baseY + 50.0, 0.24, 21.0, [NSColor.fromHex("#64B5F6"), NSColor.fromHex("#FFD54F"), NSColor.fromHex("#FFF8E7")]),
            (goalX - 114.0, baseY + 44.0, 0.48, 19.0, [NSColor.fromHex("#FF8A65"), NSColor.fromHex("#47B881"), NSColor.fromHex("#FFD54F")]),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.75)

        // 2. 火车烟囱与站台上空欢庆彩虹蒸汽烟圈升腾
        let ringHexes = ["#FF8A65", "#FFD54F", "#47B881", "#64B5F6", "#FFF8E7"]
        let ringCount = 10
        let ringDur: CGFloat = 1.95
        for i in 0..<ringCount {
            let t = ((celebrationTime + CGFloat(i) * (ringDur / CGFloat(ringCount)))
                .truncatingRemainder(dividingBy: ringDur)) / ringDur
            let originX = (i % 2 == 0) ? (goalX - 36.0) : (goalX - 10.0)
            let px = originX - t * 22.0 + sin(t * 5.2 + CGFloat(i) * 1.5) * 6.5
            let py = baseY + 34.0 + t * 34.0
            let fade = t < 0.14 ? (t / 0.14) : max(0.0, (1.0 - t) / 0.86)
            let col = NSColor.fromHex(ringHexes[i % ringHexes.count])
            if i % 2 == 0 {
                // 欢乐小蒸汽烟圈（环形描边）
                let rx = 2.6 + t * 4.8
                let ry = 1.6 + t * 2.5
                ctx.saveGState()
                ctx.setStrokeColor(col.withAlphaComponent(0.82 * fade).cgColor)
                ctx.setLineWidth(max(0.8, 1.8 - t * 0.9))
                ctx.strokeEllipse(in: CGRect(x: px - rx, y: py - ry, width: rx * 2, height: ry * 2))
                ctx.restoreGState()
            } else {
                drawSteamPuff(ctx: ctx, cx: px, cy: py, r: 2.2 + t * 2.8, tint: col, alpha: 0.76 * fade)
            }
        }

        // 3. 站台上空轻落彩虹星尘与小纸屑
        let span = max(160.0, (goalX - runnerX) + 110.0)
        let fallDur: CGFloat = 2.4
        let confettiHexes = ["#FFD54F", "#FF8A65", "#47B881", "#64B5F6", "#FFF8E7"]
        for i in 0..<18 {
            let t = ((celebrationTime + CGFloat(i) * 0.137).truncatingRemainder(dividingBy: fallDur)) / fallDur
            let seed = CGFloat((i * 47 + 19) % 100) / 100.0
            let px = goalX + 16.0 - seed * span + sin(t * 6.0 + CGFloat(i) * 1.3) * 5.5
            let py = baseY + 68.0 - t * 62.0
            let fade = t < 0.12 ? (t / 0.12) : (t > 0.78 ? max(0.0, (1.0 - t) / 0.22) : 1.0)
            let col = NSColor.fromHex(confettiHexes[i % confettiHexes.count])
            ctx.saveGState()
            if i % 3 == 0 {
                ctx.setFillColor(col.withAlphaComponent(0.94 * fade).cgColor)
                drawStar4(ctx: ctx, cx: px, cy: py, r: 2.2 + CGFloat(i % 2) * 0.8)
            } else {
                ctx.translateBy(x: px, y: py)
                ctx.rotate(by: phaseTime * (i % 2 == 0 ? 3.2 : -2.8) + CGFloat(i))
                ctx.setFillColor(col.withAlphaComponent(0.90 * fade).cgColor)
                ctx.fill(CGRect(x: -2.0, y: -1.1, width: 4.0, height: 2.2))
            }
            ctx.restoreGState()
        }
    }
}
