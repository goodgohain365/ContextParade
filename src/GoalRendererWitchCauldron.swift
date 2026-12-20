import AppKit
import CoreGraphics
import Foundation
import ImageIO

// MARK: - 07_autumn_witch: 放大版大捣药罐分层素材缓存（严格原图加载，零硬编码路径、零裁边偏移）

private final class WitchCauldronAssets {
    let potBack: CGImage?
    let potFront: CGImage?
    let skeletonUpper: CGImage?
    let skeletonFootL: CGImage?
    let skeletonFootR: CGImage?
    let skeletonHandL: CGImage?
    let skeletonHandR: CGImage?
    let pumpkinBow: CGImage?
    let pumpkinPlain: CGImage?

    private static var cache: [String: WitchCauldronAssets] = [:]

    static func load(from skinDirectory: URL?) -> WitchCauldronAssets? {
        guard let dir = skinDirectory else { return nil }
        let key = dir.standardizedFileURL.path
        if let existing = cache[key] {
            return existing
        }
        let loaded = WitchCauldronAssets(dir: dir)
        cache[key] = loaded
        return loaded
    }

    private init(dir: URL) {
        self.potBack = Self.loadRawCGImage(dir.appendingPathComponent("goal.png"))
        self.potFront = Self.loadRawCGImage(dir.appendingPathComponent("cauldron_front.png"))
        self.skeletonUpper = Self.loadRawCGImage(dir.appendingPathComponent("skeleton_upper.png"))
        self.skeletonFootL = Self.loadRawCGImage(dir.appendingPathComponent("skeleton_foot_l.png"))
        self.skeletonFootR = Self.loadRawCGImage(dir.appendingPathComponent("skeleton_foot_r.png"))
        self.skeletonHandL = Self.loadRawCGImage(dir.appendingPathComponent("skeleton_hand_l.png"))
        self.skeletonHandR = Self.loadRawCGImage(dir.appendingPathComponent("skeleton_hand_r.png"))
        self.pumpkinBow = Self.loadRawCGImage(dir.appendingPathComponent("pumpkin_bow.png"))
        self.pumpkinPlain = Self.loadRawCGImage(dir.appendingPathComponent("pumpkin_plain.png"))
    }

    func skeletonImage(for kind: CauldronSkeletonActor.Kind) -> CGImage? {
        switch kind {
        case .upper: return skeletonUpper
        case .footLeft: return skeletonFootL
        case .footRight: return skeletonFootR
        case .handLeft: return skeletonHandL
        case .handRight: return skeletonHandR
        }
    }

    /// 使用 ImageIO 加载原始像素尺寸 PNG，保证 goal.png 与 cauldron_front.png 亚像素 100% 重合
    private static func loadRawCGImage(_ url: URL) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }
}

extension GoalRenderer {
    // MARK: - 07_autumn_witch: 放大版大捣药罐煮 3 个翻滚小南瓜灯（真景深 4 层沸腾动效）

    static func drawPumpkinLanternGoal(
        ctx: CGContext,
        goalSprite: CGImage?,
        skinDirectory: URL? = nil,
        goalHeight: CGFloat,
        centerX: CGFloat,
        baseY: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        let assets = WitchCauldronAssets.load(from: skinDirectory)
        let backImg = assets?.potBack ?? goalSprite
        let frontImg = assets?.potFront

        let aspect: CGFloat = {
            if let cg = backImg, cg.height > 0 {
                return CGFloat(cg.width) / CGFloat(cg.height)
            }
            return 224.0 / 210.0
        }()
        let drawH = goalHeight
        let w = drawH * aspect

        // 统一锅局部坐标系（poleCenterX = W - 22 -> potCenterX = W - 31.5，锅宽约 42.7pt，左右留足放大后地面南瓜空间）
        let potCenterX = centerX - 9.5
        let potBaseY = baseY - 1.5

        // 三态沸腾速率与锅身微动参数
        let boilRate: CGFloat = level == .red ? 2.05 : (level == .yellow ? 1.42 : 1.0)
        let stirSpeed: CGFloat = level == .red ? 4.95 : (level == .yellow ? 3.55 : 2.40)
        let potFloatY: CGFloat = level == .red
            ? (abs(sin(phaseTime * 8.4)) * 1.15)
            : (level == .yellow ? (sin(phaseTime * 3.8) * 0.35) : 0.0)
        let potJitterX: CGFloat = level == .red
            ? (sin(phaseTime * 28.0) * 0.45)
            : (level == .yellow ? (sin(phaseTime * 14.0) * 0.14) : 0.0)
        let potScale: CGFloat = level == .red
            ? (1.0 + 0.028 * abs(sin(phaseTime * 7.2)))
            : (level == .yellow ? (1.0 + 0.013 * sin(phaseTime * 3.8)) : 1.0)

        ctx.saveGState()

        // 0. 底层氛围光：灶火暖橙微光 + 锅口翠绿/魔紫魔药光晕 + 黄/红灯魔法呼吸外环
        drawCauldronAmbientGlow(
            ctx: ctx,
            potCenterX: potCenterX,
            potBaseY: potBaseY,
            w: w,
            drawH: drawH,
            level: level,
            phaseTime: phaseTime
        )

        // 进入统一锅局部变换矩阵：Layer 1 ~ Layer 4 共享完全一致的平移/缩放，杜绝前后锅层错位
        ctx.saveGState()
        ctx.translateBy(x: potCenterX + potJitterX, y: potBaseY + potFloatY)
        ctx.scaleBy(x: potScale, y: potScale)

        let potRect = CGRect(x: -w * 0.5, y: 0.0, width: w, height: drawH)

        // Layer 1: 大捣药罐后层原图 + 锅内底汤翻滚紫绿旋涡流光
        if let cg = backImg {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: potRect)
        } else {
            drawFallbackCauldron(ctx: ctx, w: w, h: drawH)
        }
        drawCauldronBrothSwirl(
            ctx: ctx,
            w: w,
            h: drawH,
            boilRate: boilRate,
            phaseTime: phaseTime
        )

        // Layer 2 & 3A: 翻滚骷髅骨架（上半身/双脚/双手轮番露出）与 3 个小南瓜灯按 3D depth 排序交错绘制
        let orbitSpeed = stirSpeed * 0.56

        enum PotActor {
            case skeleton(CauldronSkeletonActor)
            case pumpkin(index: Int, depth: CGFloat, theta: CGFloat)

            var depth: CGFloat {
                switch self {
                case .skeleton(let sk): return sk.depth
                case .pumpkin(_, let d, _): return d
                }
            }
        }

        let skeletonActors = makeTumblingSkeletonActors(
            w: w,
            h: drawH,
            level: level,
            boilRate: boilRate,
            phaseTime: phaseTime
        )
        var actors: [PotActor] = skeletonActors.map { .skeleton($0) }
        for i in 0..<3 {
            let theta = phaseTime * orbitSpeed + CGFloat(i) * (2.0 * .pi / 3.0)
            actors.append(.pumpkin(index: i, depth: cos(theta), theta: theta))
        }
        actors.sort { $0.depth < $1.depth }

        for actor in actors {
            switch actor {
            case .skeleton(let sk):
                drawTumblingSkeletonActor(
                    ctx: ctx,
                    actor: sk,
                    image: assets?.skeletonImage(for: sk.kind),
                    w: w,
                    h: drawH,
                    level: level
                )
            case .pumpkin(let idx, let depth, let theta):
                let img = (idx == 1) ? (assets?.pumpkinBow ?? assets?.pumpkinPlain) : assets?.pumpkinPlain
                drawBoilingPumpkin(
                    ctx: ctx,
                    image: img,
                    index: idx,
                    depth: depth,
                    theta: theta,
                    w: w,
                    h: drawH,
                    level: level,
                    boilRate: boilRate,
                    phaseTime: phaseTime
                )
            }
        }

        // Layer 3B: 沸腾汤汁前涌层（交错翠绿/紫光沸腾浪弧 + 液面鼓包/破裂沸泡 + 飞溅汤汁滴）
        drawBoilingSurfaceAndSplashes(
            ctx: ctx,
            w: w,
            h: drawH,
            level: level,
            boilRate: boilRate,
            phaseTime: phaseTime
        )

        // Layer 4: 大捣药罐前唇遮挡层 + 喷射战士风格彩色油漆溅射（同透明层 sourceAtop 严格贴合罐壁不脏背景）
        if let fg = frontImg {
            ctx.saveGState()
            ctx.beginTransparencyLayer(in: potRect, auxiliaryInfo: nil)
            ctx.interpolationQuality = .high
            ctx.draw(fg, in: potRect)
            drawCauldronInkSplatters(
                ctx: ctx,
                potRect: potRect,
                w: w,
                h: drawH,
                level: level,
                phaseTime: phaseTime
            )
            ctx.endTransparencyLayer()
            ctx.restoreGState()
        }

        ctx.restoreGState()

        // Layer 4B: 地上躺着的 2 个一大一小、东倒西歪的坏南瓜灯
        drawBrokenGroundPumpkins(
            ctx: ctx,
            pumpkinImage: assets?.pumpkinPlain,
            potCenterX: potCenterX,
            potBaseY: potBaseY,
            w: w,
            level: level,
            phaseTime: phaseTime
        )

        // Layer 5: 锅口表层魔药蒸汽雾 + 咕嘟上升高光泡泡 + 魔法星辉 + 轻落秋枫叶
        drawCauldronTopEffects(
            ctx: ctx,
            potCenterX: potCenterX + potJitterX,
            potBaseY: potBaseY + potFloatY,
            w: w,
            drawH: drawH,
            level: level,
            phaseTime: phaseTime
        )

        ctx.restoreGState()
    }

    // MARK: - Sub-layers: Ambient Glow & Hearth Fire

    private static func drawCauldronAmbientGlow(
        ctx: CGContext,
        potCenterX: CGFloat,
        potBaseY: CGFloat,
        w: CGFloat,
        drawH: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        let cs = CGColorSpaceCreateDeviceRGB()

        // 0A. 锅底暖橙灶火摇曳微光（烘托持续加热煮沸）
        let fireFlicker = 0.82 + 0.18 * sin(phaseTime * 9.5) * cos(phaseTime * 4.3)
        let fireAlpha: CGFloat = (level == .red ? 0.66 : (level == .yellow ? 0.48 : 0.34)) * fireFlicker
        if let fireGrad = CGGradient(
            colorSpace: cs,
            colorComponents: [
                1.00, 0.72, 0.24, fireAlpha,
                1.00, 0.36, 0.12, fireAlpha * 0.48,
                0.85, 0.18, 0.08, 0.0,
            ],
            locations: [0.0, 0.52, 1.0],
            count: 3
        ) {
            ctx.saveGState()
            ctx.translateBy(x: potCenterX, y: potBaseY + 3.0)
            ctx.scaleBy(x: 1.55, y: 0.42)
            ctx.drawRadialGradient(
                fireGrad,
                startCenter: .zero,
                startRadius: 1.0,
                endCenter: .zero,
                endRadius: w * 0.36,
                options: []
            )
            ctx.restoreGState()
        }

        // 0B. 锅口翠绿<->魔紫双色呼吸魔药辉光
        let brewMix = 0.5 + 0.5 * sin(phaseTime * (level == .red ? 5.6 : (level == .yellow ? 3.5 : 2.1)))
        let brewAlpha: CGFloat = (level == .red ? 0.58 : (level == .yellow ? 0.44 : 0.30))
            * (0.88 + 0.12 * sin(phaseTime * 6.2))
        let brewR: CGFloat = level == .red
            ? (24.5 + 3.0 * sin(phaseTime * 6.4))
            : (level == .yellow ? (20.5 + 2.0 * sin(phaseTime * 3.8)) : (17.5 + 1.2 * sin(phaseTime * 2.4)))
        let br: CGFloat = 0.44 + 0.32 * brewMix
        let bg: CGFloat = 0.96 - 0.52 * brewMix
        let bb: CGFloat = 0.66 + 0.34 * brewMix
        if let brewGrad = CGGradient(
            colorSpace: cs,
            colorComponents: [
                br, bg, bb, brewAlpha,
                0.75, 0.43, 1.00, 0.0,
            ],
            locations: [0.0, 1.0],
            count: 2
        ) {
            let mouthCenter = CGPoint(x: potCenterX, y: potBaseY + drawH * 0.84)
            ctx.drawRadialGradient(
                brewGrad,
                startCenter: mouthCenter,
                startRadius: 2.0,
                endCenter: mouthCenter,
                endRadius: brewR,
                options: []
            )
        }

        // 0C. 黄/红灯叠加紫金魔法呼吸外环
        if level != .green {
            let ringPulse = (phaseTime * (level == .red ? 1.45 : 0.86)).truncatingRemainder(dividingBy: 1.0)
            let ringR = drawH * 0.46 + ringPulse * (level == .red ? 10.5 : 7.0)
            let ringAlpha = (1.0 - ringPulse) * (level == .red ? 0.58 : 0.34)
            ctx.saveGState()
            let ringHex = level == .red ? "#FFAB40" : "#C06EFF"
            ctx.setStrokeColor(NSColor.fromHex(ringHex, alpha: ringAlpha).cgColor)
            ctx.setLineWidth(level == .red ? 1.45 : 1.0)
            ctx.strokeEllipse(
                in: CGRect(
                    x: potCenterX - ringR,
                    y: potBaseY + drawH * 0.50 - ringR,
                    width: ringR * 2.0,
                    height: ringR * 2.0
                )
            )
            ctx.restoreGState()
        }
    }

    // MARK: - Layer 1B: Swirling Broth Glow Inside Pot Mouth

    private static func drawCauldronBrothSwirl(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        boilRate: CGFloat,
        phaseTime: CGFloat
    ) {
        ctx.saveGState()
        let mouthRect = CGRect(x: -w * 0.37, y: h * 0.72, width: w * 0.74, height: h * 0.22)
        ctx.addEllipse(in: mouthRect)
        ctx.clip()

        let swirlPhase = phaseTime * 2.4 * boilRate
        // 两条旋转交错的亮翠绿与魔紫汤面流光带
        let bands: [(String, CGFloat, CGFloat, CGFloat)] = [
            ("#8AFFB8", 0.55, 0.0, 2.2),
            ("#D58CFF", 0.48, 2.1, 1.9),
            ("#E2FF99", 0.46, 4.2, 1.4),
        ]
        for (idx, (hex, alpha, off, lw)) in bands.enumerated() {
            let shiftX = sin(swirlPhase + off) * (w * 0.16)
            let baseY = h * (0.79 + CGFloat(idx) * 0.032) + cos(swirlPhase * 1.3 + off) * 1.1
            ctx.setStrokeColor(NSColor.fromHex(hex, alpha: alpha).cgColor)
            ctx.setLineWidth(lw)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: -w * 0.28 + shiftX, y: baseY))
            ctx.addQuadCurve(
                to: CGPoint(x: w * 0.24 + shiftX, y: baseY + 0.8),
                control: CGPoint(x: shiftX, y: baseY + (idx % 2 == 0 ? 3.2 : -2.6))
            )
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: - Layer 3A: 3 Tumbling Glowing Mini Jack-o'-Lanterns

    private static func drawBoilingPumpkin(
        ctx: CGContext,
        image: CGImage?,
        index: Int,
        depth: CGFloat,
        theta: CGFloat,
        w: CGFloat,
        h: CGFloat,
        level: TrafficLevel,
        boilRate: CGFloat,
        phaseTime: CGFloat
    ) {
        // 水平收紧在锅口内（大号进一步收敛，杜绝翻滚至最左/右时探出锅沿）
        let orbitRadiusX: CGFloat = (index == 1) ? (0.185 * w) : (0.230 * w)
        let px = sin(theta) * orbitRadiusX
        let depthNorm = (depth + 1.0) * 0.5 // 0=后排, 1=前排
        let depthScale = 0.89 + 0.13 * depthNorm

        // 俯视透视高度 + 沸腾起伏 + 间歇咕嘟腾跃（略微抬高露脸，同时确保底边深埋在锅前壁内不漏底）
        let basePy = (0.835 - depth * 0.042) * h
        let sizeBounceFactor: CGFloat = index == 0 ? 1.22 : (index == 2 ? 1.02 : 0.84)
        let bobAmp: CGFloat = (1.35 + 0.82 * boilRate) * sizeBounceFactor
        let boilBob = sin(phaseTime * (3.8 * boilRate) + CGFloat(index) * 2.15) * bobAmp
        let hopHeight: CGFloat = (level == .red ? 4.2 : (level == .yellow ? 2.8 : 1.75)) * sizeBounceFactor
        let boilHop = pow(max(0.0, sin(phaseTime * (1.72 * boilRate) + CGFloat(index) * 2.094)), 3.0) * hopHeight
        let py = max(0.72 * h, basePy + boilBob + boilHop)

        // 大幅/360° 翻滚旋转（大号沉稳、中号欢快、小号最快最灵活）
        let rollSpeed: CGFloat = index == 1 ? 1.32 : (index == 2 ? -1.85 : 2.38)
        let spinBase = phaseTime * rollSpeed * boilRate
        let rollAngle = spinBase + 0.36 * sin(spinBase * 2.0) + CGFloat(index) * 1.15

        // 加大后的大 / 中 / 小三档梯队（21.5pt 大蝴蝶结、16.5pt 中号、12.2pt 小号，严丝合缝在锅口内翻滚）
        let baseSize: CGFloat = index == 1 ? 21.5 : (index == 2 ? 16.5 : 12.2)
        let ph = baseSize * depthScale
        let pAspect: CGFloat = {
            if let cg = image, cg.height > 0 {
                return CGFloat(cg.width) / CGFloat(cg.height)
            }
            return index == 1 ? (145.0 / 160.0) : (145.0 / 154.0)
        }()
        let pw = ph * pAspect

        ctx.saveGState()
        ctx.translateBy(x: px, y: py)

        // 小南瓜自身暖橙金烛光微晕（与紫绿魔药汤冷暖撞色）
        let flicker = 0.84 + 0.16 * sin(phaseTime * 8.2 + CGFloat(index) * 2.3)
        let glowAlpha: CGFloat = (level == .red ? 0.52 : (level == .yellow ? 0.40 : 0.30)) * flicker
        if let glow = CGGradient(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            colorComponents: [
                1.00, 0.78, 0.30, glowAlpha,
                1.00, 0.48, 0.14, 0.0,
            ],
            locations: [0.0, 1.0],
            count: 2
        ) {
            ctx.drawRadialGradient(
                glow,
                startCenter: .zero,
                startRadius: 1.0,
                endCenter: .zero,
                endRadius: ph * 0.72,
                options: []
            )
        }

        // 旋转绘制小南瓜贴图
        ctx.saveGState()
        ctx.rotate(by: rollAngle)
        if let cg = image {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: -pw * 0.5, y: -ph * 0.5, width: pw, height: ph))
        } else {
            ctx.setFillColor(NSColor.fromHex("#FF8A3D").cgColor)
            ctx.fillEllipse(in: CGRect(x: -pw * 0.45, y: -ph * 0.45, width: pw * 0.9, height: ph * 0.9))
        }
        ctx.restoreGState()

        // 贴在南瓜入汤腰线处的淡淡翠绿泡沫环（增强浸汤翻滚实感）
        let foamY = (h * 0.78 - py)
        if foamY > -ph * 0.46 && foamY < ph * 0.25 {
            ctx.setStrokeColor(NSColor.fromHex("#B9FFD6", alpha: 0.62).cgColor)
            ctx.setLineWidth(1.1)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: -pw * 0.38, y: foamY))
            ctx.addQuadCurve(
                to: CGPoint(x: pw * 0.38, y: foamY),
                control: CGPoint(x: 0.0, y: foamY - 1.8)
            )
            ctx.strokePath()
        }

        ctx.restoreGState()
    }

    // MARK: - Layer 3B: Boiling Broth Waves, Popping Blisters & Flying Droplets

    private static func drawBoilingSurfaceAndSplashes(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        level: TrafficLevel,
        boilRate: CGFloat,
        phaseTime: CGFloat
    ) {
        let waveAmp: CGFloat = level == .red ? 2.45 : (level == .yellow ? 1.85 : 1.35)
        let leftX = -w * 0.375
        let rightX = w * 0.375
        let span = rightX - leftX
        let bottomFillY = h * 0.64 // 深埋于 cauldron_front 不透明前唇内，由 Layer 4 完美切齐轮廓

        // 1. 后涌波浪（魔幻紫绿交织汤浪）
        ctx.saveGState()
        let steps = 16
        ctx.beginPath()
        ctx.move(to: CGPoint(x: leftX, y: bottomFillY))
        for s in 0...steps {
            let frac = CGFloat(s) / CGFloat(steps)
            let x = leftX + frac * span
            let arch = (1.0 - pow((frac - 0.5) * 2.0, 2.0)) * 2.2
            let crest = sin(frac * .pi * 3.0 - phaseTime * 4.2 * boilRate) * waveAmp
                + cos(frac * .pi * 5.0 + phaseTime * 3.1 * boilRate) * (waveAmp * 0.45)
            let y = h * 0.768 + arch + crest
            ctx.addLine(to: CGPoint(x: x, y: y))
        }
        ctx.addLine(to: CGPoint(x: rightX, y: bottomFillY))
        ctx.closePath()
        ctx.setFillColor(NSColor.fromHex("#A56BFF", alpha: 0.50).cgColor)
        ctx.fillPath()

        // 2. 前涌沸腾主浪（高饱和荧光翠绿汤面 + 亮白绿沸沫边缘高光）
        let frontPath = CGMutablePath()
        let crestPath = CGMutablePath()
        frontPath.move(to: CGPoint(x: leftX, y: bottomFillY))
        for s in 0...steps {
            let frac = CGFloat(s) / CGFloat(steps)
            let x = leftX + frac * span
            // 贴合前唇凹弧微下沉，让中央亮绿浪花与两侧边缘齐平翻涌
            let lipArc = pow((frac - 0.5) * 2.0, 2.0) * 1.4
            let crest = sin(frac * .pi * 3.4 + phaseTime * 5.0 * boilRate) * waveAmp
                + sin(frac * .pi * 6.2 - phaseTime * 6.4 * boilRate) * (waveAmp * 0.42)
            let y = h * 0.758 + lipArc + crest
            let pt = CGPoint(x: x, y: y)
            frontPath.addLine(to: pt)
            if s == 0 { crestPath.move(to: pt) } else { crestPath.addLine(to: pt) }
        }
        frontPath.addLine(to: CGPoint(x: rightX, y: bottomFillY))
        frontPath.closeSubpath()

        ctx.addPath(frontPath)
        ctx.setFillColor(NSColor.fromHex("#62F59D", alpha: 0.76).cgColor)
        ctx.fillPath()

        ctx.addPath(crestPath)
        ctx.setStrokeColor(NSColor.fromHex("#DCFFE8", alpha: 0.90).cgColor)
        ctx.setLineWidth(1.15)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // 3. 液面鼓包沸泡（周期胀大 -> 亮白高光 -> 破裂扩散小环）
        let blisterCount = level == .red ? 7 : (level == .yellow ? 5 : 4)
        let blisterDur: CGFloat = level == .red ? 0.78 : (level == .yellow ? 1.05 : 1.38)
        for i in 0..<blisterCount {
            let t = ((phaseTime + CGFloat(i) * (blisterDur / CGFloat(blisterCount)))
                .truncatingRemainder(dividingBy: blisterDur)) / blisterDur
            let seedX = (CGFloat((i * 37 + 11) % 13) / 12.0 - 0.5) * 2.0
            let bx = seedX * (w * 0.30) + sin(phaseTime * 2.0 + CGFloat(i)) * 1.5
            let by = h * (0.77 + CGFloat(i % 3) * 0.024)
            let maxR: CGFloat = 2.0 + CGFloat(i % 3) * 0.75
            let hex = (i % 3 == 0) ? "#C88AFF" : "#7DFFAE"

            if t < 0.76 {
                // 胀大鼓泡阶段
                let grow = sin((t / 0.76) * (.pi * 0.5))
                let r = max(0.6, maxR * grow)
                drawPotionBubble(
                    ctx: ctx,
                    cx: bx,
                    cy: by + grow * 1.4,
                    r: r,
                    color: NSColor.fromHex(hex),
                    alpha: 0.92
                )
            } else {
                // 破裂成细小扩散波纹环 + 2 颗微珠
                let pop = (t - 0.76) / 0.24
                let ringR = maxR * (1.0 + pop * 0.85)
                let popAlpha = max(0.0, 1.0 - pop) * 0.85
                ctx.saveGState()
                ctx.setStrokeColor(NSColor.fromHex("#E6FFF0", alpha: popAlpha).cgColor)
                ctx.setLineWidth(0.75)
                ctx.strokeEllipse(in: CGRect(x: bx - ringR, y: by - ringR * 0.55, width: ringR * 2.0, height: ringR * 1.1))
                ctx.restoreGState()
            }
        }

        // 4. 沸腾飞溅汤汁滴（沿抛物线跃起又回落，带亮色芯与深色细边保障深浅底清晰）
        let dropCount = level == .red ? 7 : (level == .yellow ? 5 : 4)
        let dropDur: CGFloat = level == .red ? 0.82 : (level == .yellow ? 1.08 : 1.35)
        let dropColors = ["#72F5A8", "#C87DFF", "#B9FF66", "#FFD54F"]
        for d in 0..<dropCount {
            let dt = ((phaseTime + CGFloat(d) * (dropDur / CGFloat(dropCount)) + 0.17)
                .truncatingRemainder(dividingBy: dropDur)) / dropDur
            let dir: CGFloat = (d % 2 == 0 ? 1.0 : -1.0)
            let startX = (CGFloat((d * 29 + 7) % 11) / 10.0 - 0.5) * (w * 0.52)
            let spreadX = dir * (4.0 + CGFloat(d % 3) * 3.4) * dt
            let peakH: CGFloat = (level == .red ? 15.5 : (level == .yellow ? 12.0 : 8.5)) + CGFloat(d % 3) * 2.4
            let parabola = 4.0 * dt * (1.0 - dt) // 0 -> 1 -> 0
            let dx = startX + spreadX
            let dy = h * 0.79 + parabola * peakH
            let fade = dt < 0.12 ? (dt / 0.12) : (dt > 0.82 ? max(0.0, (1.0 - dt) / 0.18) : 1.0)
            let r: CGFloat = (1.15 + CGFloat(d % 2) * 0.45) * (0.75 + 0.35 * parabola)
            let col = NSColor.fromHex(dropColors[d % dropColors.count])

            ctx.saveGState()
            ctx.setFillColor(col.withAlphaComponent(0.95 * fade).cgColor)
            ctx.setStrokeColor(NSColor.fromHex("#1F4B38", alpha: 0.65 * fade).cgColor)
            ctx.setLineWidth(0.45)
            let dropRect = CGRect(x: dx - r, y: dy - r * 1.15, width: r * 2.0, height: r * 2.3)
            ctx.fillEllipse(in: dropRect)
            ctx.strokeEllipse(in: dropRect)
            ctx.restoreGState()
        }
    }

    // MARK: - Layer 5: Rising Potion Mist, Glossy Bubbles, Stars & Autumn Leaves

    private static func drawCauldronTopEffects(
        ctx: CGContext,
        potCenterX: CGFloat,
        potBaseY: CGFloat,
        w: CGFloat,
        drawH: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        let mouthY = potBaseY + drawH * 0.84

        // 5A. 锅口 3 缕袅袅紫绿魔药雾
        let mistColors = ["#72F5A8", "#C06EFF", "#9BFFCA"]
        let mistBaseAlpha: CGFloat = level == .red ? 0.44 : (level == .yellow ? 0.34 : 0.24)
        for m in 0..<3 {
            let mt = (phaseTime * (level == .red ? 0.92 : 0.58) + CGFloat(m) * 0.33).truncatingRemainder(dividingBy: 1.0)
            let mAlpha = sin(mt * .pi) * mistBaseAlpha
            if mAlpha < 0.03 { continue }
            let mx0 = potCenterX + (CGFloat(m) - 1.0) * (w * 0.20)
            let my0 = mouthY + mt * 3.0
            let rise = 10.0 + mt * 10.5
            let sway = sin(phaseTime * 3.1 + CGFloat(m) * 2.1) * 3.2
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.fromHex(mistColors[m], alpha: mAlpha).cgColor)
            ctx.setLineWidth(1.45 - 0.50 * mt)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: mx0, y: my0))
            ctx.addCurve(
                to: CGPoint(x: mx0 + sway, y: my0 + rise),
                control1: CGPoint(x: mx0 - 3.0, y: my0 + rise * 0.36),
                control2: CGPoint(x: mx0 + 3.0 + sway * 0.5, y: my0 + rise * 0.72)
            )
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 5B. 咕嘟上升高光魔药泡泡
        let bubbleCount = level == .red ? 7 : (level == .yellow ? 5 : 4)
        let bubbleDur: CGFloat = level == .red ? 1.35 : (level == .yellow ? 1.80 : 2.30)
        let bubbleHexes = ["#72F5A8", "#C06EFF", "#9BFFCA", "#D896FF"]
        for b in 0..<bubbleCount {
            let bt = ((phaseTime + CGFloat(b) * (bubbleDur / CGFloat(bubbleCount)))
                .truncatingRemainder(dividingBy: bubbleDur)) / bubbleDur
            let xOff = (CGFloat((b * 41 + 3) % 13) / 12.0 - 0.5) * (w * 0.62)
            let bx = potCenterX + xOff + sin(bt * 6.0 + CGFloat(b) * 1.8) * 2.5
            let by = mouthY - 2.0 + bt * (level == .red ? 22.0 : 18.0)
            let radius = (1.40 + CGFloat(b % 3) * 0.55) * (0.72 + 0.50 * sin(bt * .pi * 0.85))
            let bAlpha = bt < 0.14 ? (bt / 0.14) : (bt > 0.76 ? max(0.0, (1.0 - bt) / 0.24) : 1.0)
            drawPotionBubble(
                ctx: ctx,
                cx: bx,
                cy: by,
                r: radius,
                color: NSColor.fromHex(bubbleHexes[b % bubbleHexes.count]),
                alpha: 0.92 * bAlpha
            )
        }

        // 5C. 锅周闪烁四芒/五芒魔法星辉
        let glints: [(CGFloat, CGFloat, CGFloat, String)] = [
            ( w * 0.44, drawH * 0.88, 0.0, "#FFD54F"),
            (-w * 0.42, drawH * 0.90, 1.7, "#72F5A8"),
            ( w * 0.06, drawH * 1.12, 3.3, "#C06EFF"),
            ( w * 0.46, drawH * 0.34, 4.9, "#FFF3B0"),
        ]
        let glintSpeed: CGFloat = level == .red ? 7.2 : (level == .yellow ? 4.6 : 2.8)
        for (gx, gy, ph, hex) in glints {
            let p = max(0.0, sin(phaseTime * glintSpeed + ph))
            if p < 0.22 { continue }
            ctx.saveGState()
            ctx.setFillColor(NSColor.fromHex(hex, alpha: 0.92 * p).cgColor)
            drawStar4(ctx: ctx, cx: potCenterX + gx, cy: potBaseY + gy, r: 1.35 + 1.55 * p)
            ctx.restoreGState()
        }

        if level != .green {
            let runeCount = level == .red ? 4 : 3
            let runeDur: CGFloat = level == .red ? 1.55 : 2.25
            for i in 0..<runeCount {
                let t = ((phaseTime + CGFloat(i) * (runeDur / CGFloat(runeCount)))
                    .truncatingRemainder(dividingBy: runeDur)) / runeDur
                let rx = potCenterX + (CGFloat(i % 3) - 1.0) * (w * 0.26) + sin(t * 5.0 + CGFloat(i)) * 2.8
                let ry = mouthY + 2.0 + t * 17.5
                let fade = sin(t * .pi)
                let col = i % 2 == 0 ? NSColor.fromHex("#C06EFF") : NSColor.fromHex("#FFD54F")
                drawStar5(ctx: ctx, cx: rx, cy: ry, rOuter: 2.15, rInner: 0.95, color: col.withAlphaComponent(0.88 * fade))
            }
        }

        // 5D. 锅周轻落秋日小枫叶
        let ambientCount = level == .red ? 6 : (level == .yellow ? 4 : 3)
        let fallDur: CGFloat = 2.95
        let leafHexes = ["#FF7043", "#FF5252", "#FFA726"]
        for i in 0..<ambientCount {
            let t = ((phaseTime + CGFloat(i) * (fallDur / CGFloat(ambientCount)))
                .truncatingRemainder(dividingBy: fallDur)) / fallDur
            let startX = potCenterX + (CGFloat(i % 3) - 1.0) * (w * 0.36) + 2.0
            let px = startX - 11.5 * t + sin(t * 5.4 + CGFloat(i) * 1.8) * 3.8
            let py = potBaseY + drawH * 1.04 - t * (drawH * 0.92)
            let fade = t < 0.16 ? (t / 0.16) : (t > 0.72 ? max(0.0, (1.0 - t) / 0.28) : 1.0)
            drawMapleLeaf(
                ctx: ctx,
                cx: px,
                cy: py,
                r: 2.35,
                angle: t * 4.2 + CGFloat(i) * 1.1,
                color: NSColor.fromHex(leafHexes[i % leafHexes.count]),
                alpha: 0.90 * fade
            )
        }
    }

    private static func drawFallbackCauldron(ctx: CGContext, w: CGFloat, h: CGFloat) {
        ctx.setFillColor(NSColor.fromHex("#3A2C4A").cgColor)
        ctx.fillEllipse(in: CGRect(x: -w * 0.44, y: h * 0.05, width: w * 0.88, height: h * 0.86))
    }

    // MARK: - 07_autumn_witch: 100% 满格紫金橙魔法星爆、枫叶雨与大锅魔药泡泡喷泉

    static func drawWitchCelebration(
        ctx: CGContext,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        // 1. 三簇万圣紫金橙魔法星爆
        let bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])] = [
            (goalX - 9.0,   baseY + 46.0, 0.00, 24.0, [NSColor.fromHex("#C06EFF"), NSColor.fromHex("#FFD54F"), NSColor.fromHex("#FF8A3D")]),
            (goalX - 66.0,  baseY + 49.0, 0.24, 21.0, [NSColor.fromHex("#FF8A3D"), NSColor.fromHex("#FF5252"), NSColor.fromHex("#FFD54F")]),
            (goalX - 120.0, baseY + 43.0, 0.48, 19.5, [NSColor.fromHex("#7B4AE2"), NSColor.fromHex("#C06EFF"), NSColor.fromHex("#FFF176")]),
        ]
        drawRadialBursts(ctx: ctx, bursts: bursts, celebrationTime: celebrationTime, loopDur: 1.72)

        // 2. 绚丽秋日枫叶雨 + 闪烁魔法星尘（从大捣药罐斜洒向飞行女巫上空）
        let rainSpan = max(165.0, (goalX - runnerX) + 125.0)
        let rainDur: CGFloat = 2.45
        let leafPalette = [
            NSColor.fromHex("#FF5252"),
            NSColor.fromHex("#FF7043"),
            NSColor.fromHex("#FF9800"),
            NSColor.fromHex("#FFB300"),
        ]
        let starPalette = [
            NSColor.fromHex("#C06EFF"),
            NSColor.fromHex("#FFD54F"),
            NSColor.fromHex("#FFF3B0"),
        ]
        for i in 0..<24 {
            let phaseOff = CGFloat(i) * 0.129
            let t = ((celebrationTime + phaseOff).truncatingRemainder(dividingBy: rainDur)) / rainDur
            let seedX = CGFloat((i * 53 + 17) % 100) / 100.0
            let startX = goalX + 18.0 - seedX * rainSpan
            let drift = -34.0 * t + sin(t * 6.5 + CGFloat(i) * 1.4) * 7.2
            let px = startX + drift
            let py = baseY + 67.0 - t * 64.0
            let fade = t < 0.12 ? (t / 0.12) : (t > 0.78 ? max(0.0, (1.0 - t) / 0.22) : 1.0)
            let spin = phaseTime * (i % 2 == 0 ? 3.0 : -2.6) + CGFloat(i) * 0.85

            if i % 3 == 0 {
                let col = starPalette[i % starPalette.count]
                if i % 6 == 0 {
                    ctx.saveGState()
                    ctx.setFillColor(col.withAlphaComponent(0.95 * fade).cgColor)
                    drawStar4(ctx: ctx, cx: px, cy: py, r: 2.3 + CGFloat(i % 2) * 0.85)
                    ctx.restoreGState()
                } else {
                    drawStar5(ctx: ctx, cx: px, cy: py, rOuter: 2.5, rInner: 1.1, color: col.withAlphaComponent(0.95 * fade))
                }
            } else {
                let r: CGFloat = 2.8 + CGFloat(i % 3) * 0.65
                let col = leafPalette[i % leafPalette.count]
                drawMapleLeaf(ctx: ctx, cx: px, cy: py, r: r, angle: spin, color: col, alpha: 0.94 * fade)
            }
        }

        // 3. 精致魔药罐口喷涌翠绿/紫金魔药泡泡喷泉（对齐锅口中心 goalX - 9.5, baseY + 32.0）
        let fountainX = goalX - 9.5
        let fountainY = baseY + 32.0
        let fountainDur: CGFloat = 1.55
        let fountainHexes = ["#72F5A8", "#C06EFF", "#FFD54F", "#9BFFCA"]
        for f in 0..<14 {
            let ft = ((celebrationTime + CGFloat(f) * (fountainDur / 14.0))
                .truncatingRemainder(dividingBy: fountainDur)) / fountainDur
            let spread = (CGFloat((f * 29 + 5) % 11) / 10.0 - 0.50) * 38.0
            let bx = fountainX + spread * ft + sin(ft * 6.8 + CGFloat(f)) * 2.6
            let peakH: CGFloat = 20.0 + CGFloat(f % 4) * 3.6
            let by = fountainY + peakH * sin(ft * .pi * 0.82) + ft * 4.0
            let bFade = ft < 0.12 ? (ft / 0.12) : (ft > 0.72 ? max(0.0, (1.0 - ft) / 0.28) : 1.0)
            let br: CGFloat = (1.65 + CGFloat(f % 3) * 0.68) * (0.78 + 0.35 * sin(ft * .pi))
            drawPotionBubble(
                ctx: ctx,
                cx: bx,
                cy: by,
                r: br,
                color: NSColor.fromHex(fountainHexes[f % fountainHexes.count]),
                alpha: 0.95 * bFade
            )
        }
    }
}
