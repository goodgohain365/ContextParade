import AppKit
import CoreGraphics
import Foundation

// MARK: - 07_autumn_witch: 沸腾大捣药罐内翻滚骷髅骨架（上半身 / 踢腾双脚 / 挥舞双手 3D 景深轮番露出）

struct CauldronSkeletonActor {
    enum Kind {
        case upper
        case footLeft
        case footRight
        case handLeft
        case handRight
    }

    let kind: Kind
    let depth: CGFloat       // 与 3 个翻滚南瓜共享 [-1, 1] 深度空间（-1 后排，+1 前排）
    let x: CGFloat           // 锅局部坐标 X
    let y: CGFloat           // 锅局部坐标 Y（贴图中心）
    let height: CGFloat      // 绘制高度
    let angleRad: CGFloat    // 倾斜/翻滚旋转角
    let scaleX: CGFloat      // 微弹性挤压/镜像
    let scaleY: CGFloat
    let surfaceX: CGFloat    // 与液面交汇点 X（用于翠绿涟漪与泡沫弧）
    let surfaceY: CGFloat    // 与液面交汇点 Y
    let emerge: CGFloat      // 0..1 露出程度（驱动涟漪与泡沫强度）
    let ripplePhase: CGFloat // 0..1 涟漪扩散相位
}

extension GoalRenderer {
    /// 平滑出水-停留-入水包络：支持起落微弹性与前段快冒、后段滑落
    private static func skeletonEnvelope(
        u: CGFloat,
        start: CGFloat,
        end: CGFloat,
        riseFrac: CGFloat = 0.22,
        fallFrac: CGFloat = 0.24
    ) -> (emerge: CGFloat, localT: CGFloat)? {
        guard u >= start && u <= end else { return nil }
        let span = max(0.001, end - start)
        let t = (u - start) / span
        let env: CGFloat
        if t < riseFrac {
            let r = t / max(0.001, riseFrac)
            // 带轻微咕嘟弹跳感的上浮曲线
            env = sin(r * (.pi * 0.5)) * (1.0 + 0.08 * sin(r * .pi))
        } else if t > (1.0 - fallFrac) {
            let f = (1.0 - t) / max(0.001, fallFrac)
            env = sin(f * (.pi * 0.5))
        } else {
            env = 1.0
        }
        let clamped = max(0.0, min(1.08, env))
        guard clamped > 0.02 else { return nil }
        return (clamped, t)
    }

    /// 根据当前沸腾相位生成在锅内翻滚露出的骷髅骨架演员列表（与 3 个南瓜灯穿插排序）
    static func makeTumblingSkeletonActors(
        w: CGFloat,
        h: CGFloat,
        level: TrafficLevel,
        boilRate: CGFloat,
        phaseTime: CGFloat
    ) -> [CauldronSkeletonActor] {
        // 绿灯约 6.6s 一轮完整翻滚（上半身+伴手 -> 倒栽葱双脚踢腾 -> 双手挣扎挥舞），黄/红灯随沸腾加速
        let cyclePeriod: CGFloat = 6.6
        let u = (phaseTime * (boilRate / cyclePeriod)).truncatingRemainder(dividingBy: 1.0)
        let bobBoost: CGFloat = level == .red ? 1.55 : (level == .yellow ? 1.22 : 1.0)
        var list: [CauldronSkeletonActor] = []

        // =====================================================================
        // 第 1 幕 (u: 0.00 ~ 0.38): 上半身骨架（骷髅头+肋骨）咕噜冒出摇摆，随后前滚扎回汤中
        //                           中段伴随左右骨头手短促探出扑腾
        // =====================================================================
        if let (env, t) = skeletonEnvelope(u: u, start: 0.00, end: 0.38, riseFrac: 0.20, fallFrac: 0.24) {
            let hUpper: CGFloat = 29.5
            // 随锅内旋涡从偏右向偏中缓缓漂移
            let driftX = (0.08 - 0.14 * t) * w + sin(t * .pi * 3.0) * (0.045 * w)
            let submergedY = h * 0.50
            let peakY = h * 1.04 + sin(phaseTime * 4.4 * boilRate) * (1.25 * bobBoost)
            let cy = submergedY + (peakY - submergedY) * env

            // 刚浮出时微微仰摇，后半段像翻跟头一样前倾一头扎回锅里
            let wobbleDeg = sin(t * .pi * 3.4) * 14.0
            let diveDeg: CGFloat = t > 0.70 ? ((t - 0.70) / 0.30) * 34.0 : (t < 0.18 ? -(1.0 - t / 0.18) * 16.0 : 0.0)
            let angleRad = (wobbleDeg + diveDeg) * .pi / 180.0
            let depth: CGFloat = 0.22 + 0.28 * sin(t * .pi)

            list.append(
                CauldronSkeletonActor(
                    kind: .upper,
                    depth: depth,
                    x: driftX,
                    y: cy,
                    height: hUpper,
                    angleRad: angleRad,
                    scaleX: 1.0,
                    scaleY: 1.0 + 0.04 * sin(t * .pi * 4.0),
                    surfaceX: driftX,
                    surfaceY: h * 0.795,
                    emerge: min(1.0, env),
                    ripplePhase: (t * 2.4).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }

        // 第 1 幕配角双手：在上半身冒头时左右轻轻探出挥舞拍水（增强生动喜剧感）
        if let (hEnvL, htL) = skeletonEnvelope(u: u, start: 0.05, end: 0.31, riseFrac: 0.26, fallFrac: 0.28) {
            let hx = -0.255 * w + sin(htL * .pi * 2.6) * (0.03 * w)
            let hy = h * 0.56 + (h * 0.99 - h * 0.56) * hEnvL + sin(phaseTime * 7.2 * boilRate) * (1.1 * bobBoost)
            let ang = (16.0 + sin(phaseTime * 9.5 * boilRate) * 18.0) * .pi / 180.0
            list.append(
                CauldronSkeletonActor(
                    kind: .handLeft,
                    depth: 0.36,
                    x: hx,
                    y: hy,
                    height: 17.5,
                    angleRad: ang,
                    scaleX: 1.0,
                    scaleY: 1.0,
                    surfaceX: hx + 1.2,
                    surfaceY: h * 0.785,
                    emerge: min(1.0, hEnvL),
                    ripplePhase: (htL * 2.0 + 0.3).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }
        if let (hEnvR, htR) = skeletonEnvelope(u: u, start: 0.09, end: 0.34, riseFrac: 0.26, fallFrac: 0.28) {
            let hx = 0.265 * w + cos(htR * .pi * 2.4) * (0.03 * w)
            let hy = h * 0.56 + (h * 0.97 - h * 0.56) * hEnvR + cos(phaseTime * 7.6 * boilRate) * (1.1 * bobBoost)
            let ang = (-16.0 + cos(phaseTime * 9.8 * boilRate + 1.1) * 18.0) * .pi / 180.0
            list.append(
                CauldronSkeletonActor(
                    kind: .handRight,
                    depth: 0.18,
                    x: hx,
                    y: hy,
                    height: 17.5,
                    angleRad: ang,
                    scaleX: 1.0,
                    scaleY: 1.0,
                    surfaceX: hx - 1.2,
                    surfaceY: h * 0.785,
                    emerge: min(1.0, hEnvR),
                    ripplePhase: (htR * 2.0 + 0.7).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }

        // =====================================================================
        // 第 2 幕 (u: 0.34 ~ 0.68): 翻跟头倒栽葱！两只小脚骨架错相交替蹬水踢腾
        // =====================================================================
        if let (fEnvL, ftL) = skeletonEnvelope(u: u, start: 0.34, end: 0.67, riseFrac: 0.20, fallFrac: 0.24) {
            let kick = sin(ftL * .pi * 6.0)
            let groupShiftX = (-0.06 + 0.13 * ftL) * w
            let fx = groupShiftX - 0.145 * w + kick * (0.022 * w)
            let fy = h * 0.53 + (h * 1.05 - h * 0.53) * fEnvL + kick * (2.6 * bobBoost)
            // 脚掌朝上微微外八，交替踩水摆动，收尾顺势倒滑入锅
            let exitTilt: CGFloat = ftL > 0.74 ? -((ftL - 0.74) / 0.26) * 26.0 : 0.0
            let ang = (8.0 + kick * 13.0 + exitTilt) * .pi / 180.0

            list.append(
                CauldronSkeletonActor(
                    kind: .footLeft,
                    depth: 0.30 + 0.24 * kick,
                    x: fx,
                    y: fy,
                    height: 24.5,
                    angleRad: ang,
                    scaleX: 1.0,
                    scaleY: 1.0 + 0.05 * max(0.0, kick),
                    surfaceX: fx,
                    surfaceY: h * 0.79,
                    emerge: min(1.0, fEnvL),
                    ripplePhase: (ftL * 3.0).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }

        if let (fEnvR, ftR) = skeletonEnvelope(u: u, start: 0.36, end: 0.69, riseFrac: 0.20, fallFrac: 0.24) {
            let kick = -sin(ftR * .pi * 6.0) // 与左脚反相交替踢腾
            let groupShiftX = (-0.06 + 0.13 * ftR) * w
            let fx = groupShiftX + 0.145 * w + kick * (0.022 * w)
            let fy = h * 0.53 + (h * 1.06 - h * 0.53) * fEnvR + kick * (2.6 * bobBoost)
            let exitTilt: CGFloat = ftR > 0.74 ? -((ftR - 0.74) / 0.26) * 22.0 : 0.0
            let ang = (-8.0 + kick * 13.0 + exitTilt) * .pi / 180.0

            list.append(
                CauldronSkeletonActor(
                    kind: .footRight,
                    depth: 0.26 + 0.24 * kick,
                    x: fx,
                    y: fy,
                    height: 24.5,
                    angleRad: ang,
                    scaleX: 1.0,
                    scaleY: 1.0 + 0.05 * max(0.0, kick),
                    surfaceX: fx,
                    surfaceY: h * 0.79,
                    emerge: min(1.0, fEnvR),
                    ripplePhase: (ftR * 3.0 + 0.5).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }

        // =====================================================================
        // 第 3 幕 (u: 0.65 ~ 0.99): 双手骨架主角时刻！一高一低伸出沸汤挥舞抓空气
        // =====================================================================
        if let (hEnvL, htL) = skeletonEnvelope(u: u, start: 0.65, end: 0.97, riseFrac: 0.20, fallFrac: 0.25) {
            let wave = sin(htL * .pi * 5.2)
            let hx = (-0.20 + 0.04 * sin(htL * .pi)) * w + wave * (0.025 * w)
            let hy = h * 0.53 + (h * 1.05 - h * 0.53) * hEnvL + wave * (2.2 * bobBoost)
            let ang = (13.0 + sin(htL * .pi * 6.5) * 20.0) * .pi / 180.0

            list.append(
                CauldronSkeletonActor(
                    kind: .handLeft,
                    depth: 0.42 + 0.16 * wave,
                    x: hx,
                    y: hy,
                    height: 22.5,
                    angleRad: ang,
                    scaleX: 1.0,
                    scaleY: 1.0 + 0.05 * abs(wave),
                    surfaceX: hx + 1.5,
                    surfaceY: h * 0.79,
                    emerge: min(1.0, hEnvL),
                    ripplePhase: (htL * 2.6).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }

        if let (hEnvR, htR) = skeletonEnvelope(u: u, start: 0.68, end: 0.99, riseFrac: 0.20, fallFrac: 0.24) {
            let wave = cos(htR * .pi * 5.2)
            let hx = (0.20 - 0.04 * sin(htR * .pi)) * w + wave * (0.025 * w)
            let hy = h * 0.53 + (h * 1.07 - h * 0.53) * hEnvR + wave * (2.2 * bobBoost)
            // 抓握微抖，模拟在魔药里扑腾抓空气的喜感
            let grabPulse = 1.0 + 0.06 * sin(htR * .pi * 8.0)
            let ang = (-11.0 + cos(htR * .pi * 6.5) * 18.0) * .pi / 180.0

            list.append(
                CauldronSkeletonActor(
                    kind: .handRight,
                    depth: 0.34 - 0.16 * wave,
                    x: hx,
                    y: hy,
                    height: 22.5,
                    angleRad: ang,
                    scaleX: grabPulse,
                    scaleY: 1.0 + 0.04 * abs(wave),
                    surfaceX: hx - 1.5,
                    surfaceY: h * 0.79,
                    emerge: min(1.0, hEnvR),
                    ripplePhase: (htR * 2.6 + 0.45).truncatingRemainder(dividingBy: 1.0)
                )
            )
        }

        return list
    }

    /// 绘制单个翻滚骷髅部件（含锅内硬裁切防漏底、魔药微晕、贴图绘制与液面翠绿涟漪泡沫）
    static func drawTumblingSkeletonActor(
        ctx: CGContext,
        actor: CauldronSkeletonActor,
        image: CGImage?,
        w: CGFloat,
        h: CGFloat,
        level: TrafficLevel
    ) {
        let aspect: CGFloat = {
            if let cg = image, cg.height > 0 {
                return CGFloat(cg.width) / CGFloat(cg.height)
            }
            switch actor.kind {
            case .upper: return 116.0 / 220.0
            case .footLeft, .footRight: return 78.0 / 180.0
            case .handLeft: return 128.0 / 180.0
            case .handRight: return 122.0 / 180.0
            }
        }()

        let drawH = actor.height
        let drawW = drawH * aspect

        // 1. 液面交界处的翠绿扩散涟漪（增强破水冒头与蹬水踢腾的沸腾真实感）
        if actor.emerge > 0.12 {
            ctx.saveGState()
            for rIdx in 0..<2 {
                let rp = (actor.ripplePhase + CGFloat(rIdx) * 0.5).truncatingRemainder(dividingBy: 1.0)
                let rAlpha = (1.0 - rp) * 0.62 * actor.emerge
                if rAlpha < 0.05 { continue }
                let rx = 2.4 + rp * 5.2
                let ry = 0.85 + rp * 1.6
                ctx.setStrokeColor(NSColor.fromHex(rIdx == 0 ? "#B6FFD6" : "#6AF2A5", alpha: rAlpha).cgColor)
                ctx.setLineWidth(0.90 - 0.35 * rp)
                ctx.strokeEllipse(
                    in: CGRect(
                        x: actor.surfaceX - rx,
                        y: actor.surfaceY - ry,
                        width: rx * 2.0,
                        height: ry * 2.0
                    )
                )
            }
            ctx.restoreGState()
        }

        // 2. 锅口上方及锅腹安全裁切区：确保任何旋转/下潜状态绝对不会穿出锅底或锅侧外缘
        ctx.saveGState()
        ctx.clip(to: CGRect(x: -w * 0.45, y: h * 0.62, width: w * 0.90, height: h * 1.25))

        // 3. 淡淡的翡翠魔药映照微晕（强化深底轮廓通透感，浅底干净不脏）
        let glowAlpha: CGFloat = (level == .red ? 0.34 : (level == .yellow ? 0.26 : 0.20)) * actor.emerge
        if glowAlpha > 0.03,
           let glow = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                0.76, 1.00, 0.88, glowAlpha,
                0.68, 0.46, 1.00, 0.0,
            ],
            locations: [0.0, 1.0],
            count: 2
           ) {
            ctx.drawRadialGradient(
                glow,
                startCenter: CGPoint(x: actor.x, y: actor.y),
                startRadius: 1.0,
                endCenter: CGPoint(x: actor.x, y: actor.y),
                endRadius: max(drawW, drawH) * 0.62,
                options: []
            )
        }

        // 4. 绘制高清 Q 版手绘骨架部件
        ctx.saveGState()
        ctx.translateBy(x: actor.x, y: actor.y)
        ctx.rotate(by: actor.angleRad)
        ctx.scaleBy(x: actor.scaleX, y: actor.scaleY)
        if let cg = image {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -drawW * 0.5, y: -drawH * 0.5, width: drawW, height: drawH))
        } else {
            ctx.setFillColor(NSColor.fromHex("#FFF6E5").cgColor)
            ctx.fillEllipse(in: CGRect(x: -drawW * 0.4, y: -drawH * 0.4, width: drawW * 0.8, height: drawH * 0.8))
        }
        ctx.restoreGState()

        // 5. 贴在骨架入汤腰线处的翠绿魔药泡沫弧
        let foamSpan = min(drawW * 0.55, 6.8)
        if actor.emerge > 0.15 {
            ctx.setStrokeColor(NSColor.fromHex("#C8FFE0", alpha: 0.68 * actor.emerge).cgColor)
            ctx.setLineWidth(1.05)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: actor.surfaceX - foamSpan, y: actor.surfaceY))
            ctx.addQuadCurve(
                to: CGPoint(x: actor.surfaceX + foamSpan, y: actor.surfaceY),
                control: CGPoint(x: actor.surfaceX, y: actor.surfaceY - 1.6)
            )
            ctx.strokePath()
        }

        ctx.restoreGState()
    }
}
