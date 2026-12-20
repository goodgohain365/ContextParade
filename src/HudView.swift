import AppKit
import CoreGraphics
import Foundation

final class HudView: NSView {
    var skin: SkinConfig
    var spriteImage: NSImage?
    var trimmedSprite: CGImage?
    var trimmedGoalSprite: CGImage?
    var tailCGImage: CGImage?
    var frontWingCGImage: CGImage?
    var abdomenCGImage: CGImage?
    var mountCGImage: CGImage?
    var limbCGEntries: [(config: LimbLayerConfig, image: CGImage)] = []
    var skinDirectory: URL?

    var displayProgress: CGFloat = 0.0
    var level: TrafficLevel = .green
    var phaseTime: CGFloat = 0.0
    var celebrationTime: CGFloat = 0.0
    var isDragUnlocked: Bool = false
    var isDemoMode: Bool = false

    private var lastTrackedProgress: CGFloat = 0.0
    private var tailPhase: CGFloat = 0.0
    private var runCyclePhase: CGFloat = 0.0
    private var swimEnergy: CGFloat = 0.45
    private var lastDrawPhaseTime: CGFloat = 0.0

    private var railCGColors: [CGColor] = []
    private var trailNSColors: [NSColor] = []
    private var burstNSColors: [NSColor] = []

    init(
        frame: NSRect,
        skin: SkinConfig,
        sprite: NSImage?,
        goalSprite: NSImage? = nil,
        tailSprite: NSImage? = nil,
        frontWingSprite: NSImage? = nil,
        abdomenSprite: NSImage? = nil,
        mountSprite: NSImage? = nil,
        limbSprites: [NSImage?] = [],
        skinDirectory: URL? = nil
    ) {
        self.skin = skin
        self.spriteImage = sprite
        super.init(frame: frame)
        self.wantsLayer = true
        self.layer?.backgroundColor = NSColor.clear.cgColor
        applySkin(
            skin,
            sprite: sprite,
            goalSprite: goalSprite,
            tailSprite: tailSprite,
            frontWingSprite: frontWingSprite,
            abdomenSprite: abdomenSprite,
            mountSprite: mountSprite,
            limbSprites: limbSprites,
            skinDirectory: skinDirectory
        )
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isOpaque: Bool { false }

    func applySkin(
        _ newSkin: SkinConfig,
        sprite: NSImage?,
        goalSprite: NSImage? = nil,
        tailSprite: NSImage? = nil,
        frontWingSprite: NSImage? = nil,
        abdomenSprite: NSImage? = nil,
        mountSprite: NSImage? = nil,
        limbSprites: [NSImage?] = [],
        skinDirectory: URL? = nil
    ) {
        self.skin = newSkin
        self.spriteImage = sprite
        self.skinDirectory = skinDirectory
        self.railCGColors = newSkin.railColors.map { NSColor.fromHex($0).cgColor }
        self.trailNSColors = newSkin.trailColors.map { NSColor.fromHex($0) }
        self.burstNSColors = newSkin.burstColors.map { NSColor.fromHex($0) }
        let hasMultiLayers = (tailSprite != nil) || (mountSprite != nil) || !limbSprites.compactMap({ $0 }).isEmpty
        if hasMultiLayers,
           let bodyCG = sprite?.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            // 多图层（摆尾锦鲤、四层振翅点水蜻蜓、四肢奔跑玉兔/红牛等）保持完全相同的原始画布尺寸，确保支点亚像素对齐
            self.trimmedSprite = bodyCG
            self.tailCGImage = tailSprite?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            self.frontWingCGImage = frontWingSprite?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            self.abdomenCGImage = abdomenSprite?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            self.mountCGImage = mountSprite?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            var entries: [(config: LimbLayerConfig, image: CGImage)] = []
            if let configs = newSkin.limbLayers {
                for (idx, cfg) in configs.enumerated() {
                    if idx < limbSprites.count,
                       let img = limbSprites[idx],
                       let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                        entries.append((config: cfg, image: cg))
                    }
                }
            }
            self.limbCGEntries = entries
        } else {
            self.trimmedSprite = sprite.flatMap { Self.makeTrimmedCGImage(from: $0) }
            self.tailCGImage = nil
            self.frontWingCGImage = nil
            self.abdomenCGImage = nil
            self.mountCGImage = nil
            self.limbCGEntries = []
        }
        self.trimmedGoalSprite = goalSprite.flatMap { Self.makeTrimmedCGImage(from: $0) }
        needsDisplay = true
    }

    private static func makeTrimmedCGImage(from img: NSImage) -> CGImage? {
        guard let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let w = cg.width, h = cg.height
        guard let ctx = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return cg }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let raw = ctx.data else { return cg }
        let ptr = raw.bindMemory(to: UInt8.self, capacity: w * h * 4)
        var minX = w, minY = h, maxX = 0, maxY = 0
        for y in 0..<h {
            for x in 0..<w {
                if ptr[(y * w + x) * 4 + 3] > 12 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard maxX > minX, maxY > minY else { return cg }
        let cropRect = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        return cg.cropping(to: cropRect) ?? cg
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        let W = bounds.width
        let H = bounds.height

        if isDragUnlocked {
            ctx.saveGState()
            let bg = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 10, yRadius: 10)
            NSColor(calibratedRed: 0.08, green: 0.14, blue: 0.28, alpha: 0.48).setFill()
            bg.fill()
            NSColor(calibratedRed: 0.35, green: 0.85, blue: 1.0, alpha: 0.9).setStroke()
            bg.lineWidth = 1.5
            bg.setLineDash([5, 4], count: 2, phase: 0)
            bg.stroke()
            drawPillText(L10n.dragHint(icon: skin.resolvedMenuIcon), at: CGPoint(x: W * 0.5, y: H - 14),
                         bg: NSColor(calibratedWhite: 0.05, alpha: 0.78),
                         fg: NSColor(calibratedRed: 0.55, green: 0.92, blue: 1.0, alpha: 1))
            ctx.restoreGState()
        }

        // Geometry: ultra-slim track along bottom edge (2.2px), Christmas tree at right end
        let trackY: CGFloat = 7.0
        let trackH: CGFloat = 2.2
        let trackX0: CGFloat = 14.0
        let poleCenterX: CGFloat = W - 22.0
        let trackX1: CGFloat = poleCenterX - 16.0
        let trackW: CGFloat = max(40.0, trackX1 - trackX0)
        let p = min(max(displayProgress, 0.0), 1.0)

        // 1. Subtle rail track & gradient progress fill
        let trackRect = CGRect(x: trackX0, y: trackY, width: trackW, height: trackH)
        let trackPath = NSBezierPath(roundedRect: trackRect, xRadius: trackH / 2, yRadius: trackH / 2)
        NSColor(calibratedWhite: 1.0, alpha: 0.18).setFill()
        trackPath.fill()

        let fillW = max(trackH, trackW * p)
        if p > 0.005 {
            let fillRect = CGRect(x: trackX0, y: trackY, width: fillW, height: trackH)
            ctx.saveGState()
            NSBezierPath(roundedRect: fillRect, xRadius: trackH / 2, yRadius: trackH / 2).addClip()
            if let grad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: railCGColors as CFArray,
                locations: nil
            ) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: trackX0, y: trackY),
                    end: CGPoint(x: trackX1, y: trackY),
                    options: []
                )
            }
            ctx.restoreGState()

            // Subtle glowing tip strictly matched to skin rail tone (traffic-light colors live on the percentage badge)
            let tipX = trackX0 + fillW
            ctx.saveGState()
            let glowColor: NSColor
            if let lastHex = skin.railColors.last {
                glowColor = NSColor.fromHex(lastHex, alpha: 0.42)
            } else {
                glowColor = NSColor.fromHex("#FFD166", alpha: 0.36)
            }
            ctx.setFillColor(glowColor.cgColor)
            ctx.fillEllipse(in: CGRect(x: tipX - 3.8, y: trackY - 0.9, width: 7.6, height: trackH + 1.8))
            ctx.restoreGState()
        }

        // 2. Advance runner animation phase & energy first so motion/underlay/sprite/overlay share exact phase
        let dt = max(0.0, min(0.1, phaseTime - lastDrawPhaseTime))
        lastDrawPhaseTime = phaseTime
        let progressDelta = abs(displayProgress - lastTrackedProgress)
        lastTrackedProgress = displayProgress
        let isMoving = progressDelta > 0.00035
        let targetEnergy: CGFloat = (isMoving || isDemoMode || level == .red) ? 1.0 : 0.42
        swimEnergy += (targetEnergy - swimEnergy) * min(1.0, dt * 5.0)
        let baseSwingSpeed = skin.tailSwingSpeed ?? 10.8
        tailPhase += dt * baseSwingSpeed * (0.55 + 0.55 * swimEnergy)
        let baseRunSpeed = skin.runCycleSpeed ?? 11.0
        runCyclePhase += dt * baseRunSpeed * (0.62 + 0.52 * swimEnergy)

        // 3. Calculate runner sprite rect & motion
        let spH = skin.spriteHeight
        let aspect: CGFloat = {
            if let cg = trimmedSprite, cg.height > 0 { return CGFloat(cg.width) / CGFloat(cg.height) }
            return 1.85
        }()
        let spW = spH * aspect
        let noseMin = trackX0 + spW * 0.88
        let noseMax = trackX1 - 6.0
        let noseX = noseMin + (noseMax - noseMin) * p
        let sleighLeft = noseX - spW
        let baseY = trackY + trackH - 2.0

        let bobFreq = skin.bobSpeed
        let flightLift: CGFloat = skin.flightLiftY ?? 0.0
        var dipFactor: CGFloat = 0.0
        if abdomenCGImage != nil {
            let dipPeriod: CGFloat = skin.abdomenDipPeriod ?? 1.85
            dipFactor = GoalRenderer.dragonflyDipState(phaseTime: phaseTime, period: dipPeriod).dipFactor
        }

        let mountY: CGFloat
        let mountTiltDeg: CGFloat
        let runnerY: CGFloat
        let tiltDeg: CGFloat
        if !limbCGEntries.isEmpty {
            let energyAmp: CGFloat = 0.72 + 0.28 * swimEnergy
            let strideLift: CGFloat = (sin(runCyclePhase) * 0.5 + 0.5)
            if mountCGImage != nil {
                let mountBob = abs(sin(phaseTime * bobFreq)) * skin.bobAmplitude * (skin.mountBobScale ?? 0.32)
                mountY = baseY + flightLift + mountBob
                mountTiltDeg = sin(phaseTime * bobFreq) * skin.tiltDegrees * (skin.mountTiltScale ?? 0.25)
                runnerY = mountY + strideLift * skin.bobAmplitude * energyAmp
            } else {
                mountY = baseY + flightLift
                mountTiltDeg = 0.0
                runnerY = baseY + flightLift + strideLift * skin.bobAmplitude * energyAmp
            }
            tiltDeg = cos(runCyclePhase) * skin.tiltDegrees * energyAmp
        } else {
            let bob = abs(sin(phaseTime * bobFreq)) * skin.bobAmplitude
            let baseTiltDeg = sin(phaseTime * bobFreq) * skin.tiltDegrees
            mountY = baseY + flightLift + bob * (skin.mountBobScale ?? 0.35)
            mountTiltDeg = baseTiltDeg * (skin.mountTiltScale ?? 0.28)
            // 蜻蜓点水时身体随尾部下压微微低伏并略微抬头，动作舒展自然
            runnerY = baseY + flightLift + bob - dipFactor * 2.6
            tiltDeg = baseTiltDeg + dipFactor * 3.2
        }

        // 4. Skin-specific particle trail behind runner
        if p > 0.02 {
            GoalRenderer.drawTrail(
                ctx: ctx,
                skin: skin,
                trailColors: trailNSColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        }

        // 5. Runner sprite (+ optional skin-specific underlay/overlay such as rolling waves or spinning wheels)
        GoalRenderer.drawRunnerUnderlay(
            ctx: ctx,
            skin: skin,
            x: sleighLeft,
            y: runnerY,
            w: spW,
            h: spH,
            baseY: baseY,
            tiltDeg: tiltDeg,
            swimEnergy: swimEnergy,
            tailPhase: tailPhase,
            phaseTime: phaseTime
        )
        drawRunnerSprite(
            ctx: ctx,
            x: sleighLeft,
            y: runnerY,
            w: spW,
            h: spH,
            tiltDeg: tiltDeg,
            dipFactor: dipFactor,
            mountY: mountY,
            mountTiltDeg: mountTiltDeg
        )
        GoalRenderer.drawRunnerOverlay(
            ctx: ctx,
            skin: skin,
            x: sleighLeft,
            y: runnerY,
            w: spW,
            h: spH,
            baseY: baseY,
            tiltDeg: tiltDeg,
            swimEnergy: swimEnergy,
            tailPhase: tailPhase,
            phaseTime: phaseTime
        )

        // 5. Right-end skin goal ornament
        GoalRenderer.drawGoal(
            ctx: ctx,
            skin: skin,
            goalSprite: trimmedGoalSprite,
            skinDirectory: skinDirectory,
            centerX: poleCenterX,
            baseY: trackY + 1.0,
            level: level,
            phaseTime: phaseTime
        )

        // 6. Status badge / percentage pill (green / yellow / red traffic-light color on badge text & hairline border)
        let pctStr = String(format: "%d%%", Int(round(p * 100)))
        let badgeY = trackY + 49.0
        let badgeShiftX: CGFloat = {
            switch skin.resolvedGoalStyle {
            case "treasure_bowl", "lantern_fu": return 6.0
            case "lotus_pond": return 14.0
            case "train_station": return 18.0
            case "pumpkin_lantern": return 18.0
            case "mid_autumn_moon": return 26.0
            default: return 0.0
            }
        }()
        if level == .red {
            GoalRenderer.drawCelebration(
                ctx: ctx,
                skin: skin,
                goalX: poleCenterX,
                runnerX: sleighLeft + spW * 0.25,
                baseY: baseY,
                celebrationTime: celebrationTime,
                phaseTime: phaseTime
            )
            let pulse = 0.72 + 0.28 * sin(phaseTime * 7.0)
            drawPillText(
                "\(skin.localizedRedBadgeText) \(pctStr)",
                at: CGPoint(x: poleCenterX - 60.0 - badgeShiftX, y: badgeY),
                bg: NSColor(calibratedRed: 0.22, green: 0.05, blue: 0.07, alpha: 0.84),
                fg: NSColor(calibratedRed: 1.00, green: 0.36, blue: 0.36, alpha: 1.0),
                border: NSColor(calibratedRed: 1.00, green: 0.34, blue: 0.34, alpha: pulse),
                borderWidth: 1.0
            )
        } else if level == .yellow {
            drawPillText(
                "\(skin.localizedYellowHintText) \(pctStr)",
                at: CGPoint(x: poleCenterX - 60.0 - badgeShiftX, y: badgeY),
                bg: NSColor(calibratedRed: 0.16, green: 0.12, blue: 0.03, alpha: 0.76),
                fg: NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.08, alpha: 1.0),
                border: NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.08, alpha: 0.62),
                borderWidth: 0.9
            )
        } else {
            let txt = isDemoMode ? "\(L10n.demoPrefix) \(pctStr)" : pctStr
            drawPillText(
                txt,
                at: CGPoint(x: poleCenterX - 44.0 - badgeShiftX, y: badgeY - 1.0),
                bg: NSColor(calibratedRed: 0.05, green: 0.11, blue: 0.08, alpha: 0.56),
                fg: NSColor(calibratedRed: 0.29, green: 0.87, blue: 0.50, alpha: 0.98),
                border: NSColor(calibratedRed: 0.29, green: 0.87, blue: 0.50, alpha: 0.38),
                borderWidth: 0.8
            )
        }
    }

    private func drawRunnerSprite(
        ctx: CGContext,
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        h: CGFloat,
        tiltDeg: CGFloat,
        dipFactor: CGFloat,
        mountY: CGFloat,
        mountTiltDeg: CGFloat
    ) {
        // Rudolph nose warm red glow
        if skin.noseGlow {
            let nx = x + w * 0.968
            let ny = y + h * 0.514
            let nr = 4.4 + 1.1 * sin(phaseTime * 6.5)
            ctx.saveGState()
            let comps: [CGFloat] = [1.0, 0.22, 0.18, 0.72, 1.0, 0.22, 0.18, 0.0]
            if let g = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(), colorComponents: comps, locations: [0, 1], count: 2) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: nx, y: ny), startRadius: 0.4,
                                       endCenter: CGPoint(x: nx, y: ny), endRadius: nr * 1.65, options: [])
            }
            ctx.restoreGState()
        }

        guard let cg = trimmedSprite else { return }

        // Optional independent mount base (e.g. auspicious cloud drifting softly underneath running rabbit)
        if let mountCG = mountCGImage {
            ctx.saveGState()
            let mcx = x + w * 0.5
            let mcy = mountY + h * 0.5
            ctx.translateBy(x: mcx, y: mcy)
            ctx.rotate(by: mountTiltDeg * .pi / 180.0)
            if skin.flipX {
                ctx.scaleBy(x: -1.0, y: 1.0)
            }
            ctx.interpolationQuality = .high
            ctx.draw(mountCG, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
            ctx.restoreGState()
        }

        ctx.saveGState()
        let cx = x + w * 0.5
        let cy = y + h * 0.5
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: tiltDeg * .pi / 180.0)
        if skin.flipX {
            ctx.scaleBy(x: -1.0, y: 1.0)
        }
        ctx.interpolationQuality = .high

        // 独立局部摆动图层（支持旋转摆尾/划桨，及 tailFlapMode == "wing_flap" 的双层薄纱翅纯正值轻振 + 独立长尾点水）
        let drawWingLayer: (CGImage, CGFloat, CGFloat, CGFloat) -> Void = { wingCG, pivX, pivY, phaseOffset in
            let wave: CGFloat = sin(self.tailPhase + phaseOffset)
            let energyScale: CGFloat = 0.72 + 0.28 * self.swimEnergy
            // 纯正值自然扑扇（0.74 .. 1.04），彻底禁止负 scaleY 翻转到腹下穿帮
            let safeScaleY: CGFloat = 0.89 + wave * (0.145 * energyScale)
            let maxRotDeg: CGFloat = self.skin.tailSwingDegrees ?? 7.5
            let rotRad: CGFloat = -wave * maxRotDeg * energyScale * .pi / 180.0
            let px: CGFloat = (pivX - 0.5) * w
            let py: CGFloat = (pivY - 0.5) * h
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.rotate(by: rotRad)
            ctx.scaleBy(x: 1.0, y: safeScaleY)
            ctx.translateBy(x: -px, y: -py)
            ctx.draw(wingCG, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
            ctx.restoreGState()
        }

        let drawAbdomenLayer = {
            guard let abdCG = self.abdomenCGImage else { return }
            let pivX: CGFloat = self.skin.abdomenPivotX ?? 0.5229
            let pivY: CGFloat = self.skin.abdomenPivotY ?? 0.2156
            let maxDipDeg: CGFloat = self.skin.abdomenDipDegrees ?? 21.0
            // 轻微平飞弹性微摆 + 周期性向下优雅弯折点水（正弧度 CCW 使左侧尾尖向下压低触水）
            let idleWaveDeg: CGFloat = sin(self.phaseTime * 3.8) * 1.4
            let dipRad: CGFloat = (dipFactor * maxDipDeg + idleWaveDeg) * .pi / 180.0
            let px: CGFloat = (pivX - 0.5) * w
            let py: CGFloat = (pivY - 0.5) * h
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.rotate(by: dipRad)
            ctx.translateBy(x: -px, y: -py)
            ctx.draw(abdCG, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
            ctx.restoreGState()
        }

        let drawTailLayers = {
            guard let tailCG = self.tailCGImage else { return }
            let basePivotX = self.skin.tailPivotX ?? 0.253
            let basePivotY = self.skin.tailPivotY ?? 0.386
            let offsets: [CGFloat] = (self.skin.tailCloneOffsetsX?.isEmpty == false)
                ? self.skin.tailCloneOffsetsX!
                : [0.0]

            if self.skin.tailFlapMode == "wing_flap" {
                drawWingLayer(tailCG, basePivotX, basePivotY, 0.0)
            } else {
                let maxDeg = self.skin.tailSwingDegrees ?? 14.0
                let tailAngle = sin(self.tailPhase) * maxDeg * (0.45 + 0.65 * self.swimEnergy) * .pi / 180.0
                for ox in offsets {
                    let shiftX = ox * w
                    let px = (basePivotX + ox - 0.5) * w
                    let py = (basePivotY - 0.5) * h
                    ctx.saveGState()
                    ctx.translateBy(x: px, y: py)
                    ctx.rotate(by: tailAngle)
                    ctx.translateBy(x: -px, y: -py)
                    ctx.draw(tailCG, in: CGRect(x: -w * 0.5 + shiftX, y: -h * 0.5, width: w, height: h))
                    ctx.restoreGState()
                }
            }
        }

        let drawLimbLayers: (Bool) -> Void = { front in
            let ampScale: CGFloat = 0.72 + 0.28 * self.swimEnergy
            for entry in self.limbCGEntries where (entry.config.inFront ?? false) == front {
                let cfg = entry.config
                let speedMul = cfg.speedMultiplier ?? 1.0
                let offset = cfg.phaseOffset ?? 0.0
                let basePhase = (cfg.syncWithTail == true) ? self.tailPhase : self.runCyclePhase
                let rawWave = sin(basePhase * speedMul + offset)
                let wave = rawWave * ampScale
                let t = (wave + 1.0) * 0.5
                let deg = cfg.swingMinDegrees + (cfg.swingMaxDegrees - cfg.swingMinDegrees) * t
                let rad = deg * .pi / 180.0
                let px = (cfg.pivotX - 0.5) * w
                let py = (cfg.pivotY - 0.5) * h
                ctx.saveGState()
                ctx.translateBy(x: px, y: py)
                ctx.rotate(by: rad)
                if let pulse = cfg.scalePulse, pulse != 0 {
                    // 阵风波峰时夸张横向“超级瓶刷炸毛”蓬松 + 高频静电哆嗦，并在同一坐标系下先绘双侧炸毛大排刺与静电长丝
                    let puff = GoalRenderer.witchCatPuffFactor(phaseTime: self.phaseTime, swimEnergy: self.swimEnergy)
                    let fluffX = 1.0 + puff * pulse * 1.32 * ampScale
                    let fluffY = 1.0 + puff * pulse * 0.52 * ampScale
                    let shiverRad = sin(self.phaseTime * 42.0) * (5.5 * puff) * .pi / 180.0
                    ctx.rotate(by: shiverRad)
                    ctx.scaleBy(x: fluffX, y: fluffY)
                }
                ctx.translateBy(x: -px, y: -py)
                if self.skin.id == "07_autumn_witch", cfg.scalePulse != nil {
                    GoalRenderer.drawWitchCatTailPuff(
                        ctx: ctx,
                        w: w,
                        h: h,
                        phaseTime: self.phaseTime,
                        swimEnergy: self.swimEnergy
                    )
                }
                ctx.draw(entry.image, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
                ctx.restoreGState()
            }
        }

        if skin.tailFlapMode == "wing_flap" {
            // 严格 4 层自然景深：1.远侧翅 -> 2.独立点水长尾 -> 3.双大眼头胸 -> 4.近侧翅（错相 0.55 rad）
            drawTailLayers()
            drawAbdomenLayer()
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
            if let frontWingCG = self.frontWingCGImage {
                let fwPivotX: CGFloat = self.skin.frontWingPivotX ?? 0.5857
                let fwPivotY: CGFloat = self.skin.frontWingPivotY ?? 0.3881
                drawWingLayer(frontWingCG, fwPivotX, fwPivotY, 0.55)
            }
        } else if skin.tailInFront == true {
            drawAbdomenLayer()
            drawLimbLayers(false)
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
            drawLimbLayers(true)
            drawTailLayers()
        } else {
            drawTailLayers()
            drawAbdomenLayer()
            drawLimbLayers(false)
            if skin.id == "07_autumn_witch" {
                GoalRenderer.drawWitchCatBodyPuff(
                    ctx: ctx,
                    w: w,
                    h: h,
                    phaseTime: self.phaseTime,
                    swimEnergy: self.swimEnergy
                )
            }
            ctx.draw(cg, in: CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
            drawLimbLayers(true)
        }
        ctx.restoreGState()
    }

    private func drawPillText(
        _ text: String,
        at center: CGPoint,
        bg: NSColor,
        fg: NSColor,
        border: NSColor? = nil,
        borderWidth: CGFloat = 0.8
    ) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10.5, weight: .semibold),
            .foregroundColor: fg,
        ]
        let ns = text as NSString
        let sz = ns.size(withAttributes: attrs)
        let padX: CGFloat = 7.0, padY: CGFloat = 2.5
        let rect = CGRect(
            x: center.x - sz.width / 2 - padX,
            y: center.y - sz.height / 2 - padY,
            width: sz.width + padX * 2,
            height: sz.height + padY * 2
        )
        let path = NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
        bg.setFill()
        path.fill()
        if let borderColor = border {
            borderColor.setStroke()
            path.lineWidth = borderWidth
            path.stroke()
        }
        ns.draw(at: CGPoint(x: rect.minX + padX, y: rect.minY + padY - 0.5), withAttributes: attrs)
    }
}
