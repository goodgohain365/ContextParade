import AppKit
import CoreGraphics
import Foundation

extension GoalRenderer {
    // MARK: - 07_autumn_witch: 罐壁喷射战士（Splatoon）风格彩色厚涂油漆泼溅

    /// 通过 Catmull-Rom 转三次贝塞尔构造平滑无接缝的单一有机闭合油漆轮廓
    private static func makeSmoothClosedPath(points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        let n = points.count
        guard n >= 3 else { return path }

        path.move(to: points[0])
        for i in 0..<n {
            let p0 = points[(i - 1 + n) % n]
            let p1 = points[i]
            let p2 = points[(i + 1) % n]
            let p3 = points[(i + 2) % n]
            let cp1 = CGPoint(
                x: p1.x + (p2.x - p0.x) / 6.0,
                y: p1.y + (p2.y - p0.y) / 6.0
            )
            let cp2 = CGPoint(
                x: p2.x - (p3.x - p1.x) / 6.0,
                y: p2.y - (p3.y - p1.y) / 6.0
            )
            path.addCurve(to: p2, control1: cp1, control2: cp2)
        }
        path.closeSubpath()
        return path
    }

    /// 构造带强烈方向冲击感的 Splatoon 单一有机泼溅形态（宽厚主滩 + 非对称尖挑甩流 + 飞溅尾滴）
    private static func drawOrganicInkSplash(
        ctx: CGContext,
        origin: CGPoint,
        scale: CGFloat,
        angleDeg: CGFloat,
        stretchX: CGFloat,
        contour: [(CGFloat, CGFloat)],
        drops: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)],
        highlightArc: [(CGFloat, CGFloat)],
        baseHex: String,
        hiHex: String,
        shadeHex: String,
        glossPulse: CGFloat
    ) {
        let pts = contour.map { CGPoint(x: $0.0 * scale, y: $0.1 * scale) }
        let mainPath = makeSmoothClosedPath(points: pts)

        let combined = CGMutablePath()
        combined.addPath(mainPath)
        for (dx, dy, rx, ry, rotDeg) in drops {
            let t = CGAffineTransform(translationX: dx * scale, y: dy * scale)
                .rotated(by: rotDeg * .pi / 180.0)
            let rX = rx * scale
            let rY = ry * scale
            combined.addEllipse(in: CGRect(x: -rX, y: -rY, width: rX * 2.0, height: rY * 2.0), transform: t)
        }

        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: angleDeg * .pi / 180.0)
        ctx.scaleBy(x: stretchX, y: 1.0)

        // 1. 柔和厚漆底影（赋予漆层贴在金属罐壁上的厚度，无生硬黑线框）
        ctx.saveGState()
        ctx.translateBy(x: 0.45, y: -0.60)
        ctx.addPath(combined)
        ctx.setFillColor(NSColor(calibratedRed: 0.05, green: 0.02, blue: 0.11, alpha: 0.44).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        // 2. 极微边缘厚涂暗底托（偏右下 0.22pt 模拟油漆厚度立体边缘）
        ctx.saveGState()
        ctx.translateBy(x: 0.22, y: -0.28)
        ctx.addPath(combined)
        ctx.setFillColor(NSColor.fromHex(shadeHex, alpha: 0.88).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        // 3. 高饱和厚漆主体填充 + 内部顺流向柔光体积渐变（严格单层无内部拼接线）
        ctx.addPath(combined)
        ctx.setFillColor(NSColor.fromHex(baseHex, alpha: 0.98).cgColor)
        ctx.fillPath()

        ctx.saveGState()
        ctx.addPath(combined)
        ctx.clip()
        let cs = CGColorSpaceCreateDeviceRGB()
        if let hi = NSColor.fromHex(hiHex, alpha: 1.0).usingColorSpace(.deviceRGB),
           let sh = NSColor.fromHex(shadeHex, alpha: 1.0).usingColorSpace(.deviceRGB),
           let grad = CGGradient(
            colorSpace: cs,
            colorComponents: [
                hi.redComponent, hi.greenComponent, hi.blueComponent, 0.56,
                hi.redComponent, hi.greenComponent, hi.blueComponent, 0.0,
                sh.redComponent, sh.greenComponent, sh.blueComponent, 0.36,
            ],
            locations: [0.0, 0.48, 1.0],
            count: 3
           ) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: -scale * 1.4, y: scale * 1.3),
                end: CGPoint(x: scale * 1.5, y: -scale * 1.3),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
        ctx.restoreGState()

        // 4. 喷射战士标志性湿润液态纯白弯月流光（饱满圆端反光 + 伴随小高光珠）
        if highlightArc.count >= 3 {
            ctx.saveGState()
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.88 * glossPulse).cgColor)
            ctx.setLineWidth(max(0.55, scale * 0.22))
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.beginPath()
            let hPts = highlightArc.map { CGPoint(x: $0.0 * scale, y: $0.1 * scale) }
            ctx.move(to: hPts[0])
            if hPts.count == 3 {
                ctx.addQuadCurve(to: hPts[2], control: hPts[1])
            } else {
                for i in 1..<(hPts.count - 1) {
                    let mid = CGPoint(x: (hPts[i].x + hPts[i + 1].x) * 0.5, y: (hPts[i].y + hPts[i + 1].y) * 0.5)
                    ctx.addQuadCurve(to: mid, control: hPts[i])
                }
                ctx.addLine(to: hPts[hPts.count - 1])
            }
            ctx.strokePath()

            // 末尾伴随一颗极精致湿润小白珠
            let last = hPts[hPts.count - 1]
            let prev = hPts[hPts.count - 2]
            let vx = last.x - prev.x
            let vy = last.y - prev.y
            let vLen = max(0.001, hypot(vx, vy))
            let dotX = last.x + (vx / vLen) * (scale * 0.34)
            let dotY = last.y + (vy / vLen) * (scale * 0.34)
            let dr = max(0.32, scale * 0.115)
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.92 * glossPulse).cgColor)
            ctx.fillEllipse(in: CGRect(x: dotX - dr, y: dotY - dr, width: dr * 2.0, height: dr * 2.0))
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    /// 绘制 3 档大小的零星随机飞溅彩色微滴（大粒/中粒/微雾，拉开油漆的疏密与景深层次）
    private static func drawScatterMicroDrops(
        ctx: CGContext,
        w: CGFloat,
        h: CGFloat,
        glossPulse: CGFloat
    ) {
        // (nx, ny, rx, ry, rotDeg, baseHex) — 刻意拉开 1.15pt / 0.70pt / 0.42pt 三级微滴尺寸
        let microDrops: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, String)] = [
            // 较大独立飞珠（~1.0–1.2pt）
            (-0.04, 0.23, 1.15, 0.80,  26.0, "#FFE600"),
            ( 0.28, 0.56, 1.02, 0.68, -22.0, "#FF3488"),
            // 中等飞溅滴（~0.65–0.85pt）
            (-0.10, 0.42, 0.74, 0.52, -18.0, "#FFE600"),
            ( 0.19, 0.39, 0.78, 0.56,  42.0, "#7A42FF"),
            ( 0.33, 0.38, 0.80, 0.54, -14.0, "#1EF578"),
            (-0.33, 0.47, 0.68, 0.50, -38.0, "#FF3488"),
            // 细小喷雾微点（~0.38–0.52pt，强化空气感与随机飞溅层次）
            (-0.02, 0.65, 0.48, 0.42, -30.0, "#7A42FF"),
            ( 0.11, 0.20, 0.46, 0.40,  15.0, "#1EF578"),
            (-0.31, 0.17, 0.44, 0.38,  10.0, "#1EF578"),
            ( 0.03, 0.34, 0.42, 0.36,  24.0, "#FFE600"),
            ( 0.23, 0.64, 0.45, 0.38,  34.0, "#FF3488"),
            (-0.15, 0.51, 0.40, 0.35, -12.0, "#7A42FF"),
        ]
        for (nx, ny, rx, ry, rotDeg, hex) in microDrops {
            ctx.saveGState()
            ctx.translateBy(x: nx * w, y: ny * h)
            ctx.rotate(by: rotDeg * .pi / 180.0)
            let rect = CGRect(x: -rx, y: -ry, width: rx * 2.0, height: ry * 2.0)

            ctx.saveGState()
            ctx.translateBy(x: 0.22, y: -0.28)
            ctx.setFillColor(NSColor(calibratedRed: 0.05, green: 0.02, blue: 0.10, alpha: 0.36).cgColor)
            ctx.fillEllipse(in: rect)
            ctx.restoreGState()

            ctx.setFillColor(NSColor.fromHex(hex, alpha: 0.96).cgColor)
            ctx.fillEllipse(in: rect)

            if rx >= 0.60 {
                let hr = min(rx, ry) * 0.38
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.84 * glossPulse).cgColor)
                ctx.fillEllipse(in: CGRect(x: -rx * 0.34 - hr, y: ry * 0.24 - hr, width: hr * 2.0, height: hr * 2.0))
            }
            ctx.restoreGState()
        }
    }

    /// 在 `cauldron_front` 独立透明层内通过 `.sourceAtop` 严格贴合罐壁绘制彩色喷射战士油漆泼溅
    static func drawCauldronInkSplatters(
        ctx: CGContext,
        potRect: CGRect,
        w: CGFloat,
        h: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        // 限制只画在罐身外壁上（y <= 0.77h，避开顶部绿汤液面），且通过 .sourceAtop 100% 锁死在 cauldron_front 轮廓内
        ctx.saveGState()
        ctx.clip(to: CGRect(x: potRect.minX, y: potRect.minY, width: potRect.width, height: h * 0.77))
        ctx.setBlendMode(.sourceAtop)

        let glossPulse: CGFloat = level == .red
            ? (0.90 + 0.10 * sin(phaseTime * 6.0))
            : (level == .yellow ? (0.93 + 0.07 * sin(phaseTime * 3.4)) : 0.96)

        // 形态 1：圆鼓液斑 + 右上细颈圆头飞甩液柱 + 底部圆头重力垂滴（纯正 Splatoon 液态，彻底告别五角星感）
        let contourPuddleDrip: [(CGFloat, CGFloat)] = [
            (-0.96,  0.05),
            (-0.88,  0.52),
            (-1.14,  0.76), // 左上短圆凸
            (-0.92,  0.94),
            (-0.52,  0.68),
            (-0.10,  0.84),
            ( 0.36,  0.74),
            ( 0.76,  1.06), // 右上细颈
            ( 1.24,  1.42), // 右上圆鼓滴头
            ( 1.44,  1.22),
            ( 1.04,  0.82),
            ( 0.76,  0.42),
            ( 0.96, -0.08), // 右侧饱满圆弧
            ( 0.74, -0.58),
            ( 0.28, -0.76),
            ( 0.22, -1.32), // 向下重力垂滴颈
            ( 0.04, -1.62), // 底部圆头垂滴
            (-0.18, -1.38),
            (-0.14, -0.82),
            (-0.62, -0.68),
            (-0.92, -0.38),
        ]

        // 形态 2：斜向甩射拉长液斑（一端厚实圆润 + 另一端细颈圆头飙射，极具撞击速度感）
        let contourWhipArc: [(CGFloat, CGFloat)] = [
            (-1.16,  0.14),
            (-0.92,  0.64),
            (-0.34,  0.82),
            ( 0.18,  0.60),
            ( 0.68,  0.84),
            ( 1.24,  1.16), // 细颈外甩圆头
            ( 1.42,  0.92),
            ( 0.92,  0.48),
            ( 0.88, -0.02),
            ( 1.18, -0.34), // 右下小圆鼓
            ( 0.96, -0.58),
            ( 0.42, -0.44),
            (-0.10, -0.68),
            (-0.58, -0.56),
            (-0.88, -0.92), // 左下小垂滴
            (-1.08, -0.74),
            (-0.92, -0.30),
        ]

        // 形态 3：紧凑圆润拍击液滴（饱满圆弧主体 + 偏右下短垂流 + 一侧微溅耳）
        let contourRoundBlob: [(CGFloat, CGFloat)] = [
            (-0.88,  0.12),
            (-0.74,  0.66),
            (-0.22,  0.90),
            ( 0.34,  0.82),
            ( 0.72,  0.54),
            ( 1.16,  0.66), // 右侧小圆耳
            ( 1.24,  0.40),
            ( 0.82,  0.16),
            ( 0.88, -0.34),
            ( 0.56, -0.74),
            ( 0.48, -1.24), // 右下自然短垂滴
            ( 0.24, -1.36),
            ( 0.12, -0.92),
            (-0.38, -0.82),
            (-0.80, -0.46),
        ]

        // 形态 4：迷你不规则豆状溅斑（小巧灵动，带一抹微尾）
        let contourMiniSplash: [(CGFloat, CGFloat)] = [
            (-0.86,  0.04),
            (-0.62,  0.62),
            ( 0.04,  0.80),
            ( 0.66,  0.66),
            ( 1.18,  0.92), // 右上小圆甩头
            ( 1.26,  0.64),
            ( 0.78,  0.22),
            ( 0.74, -0.44),
            ( 0.16, -0.76),
            (-0.54, -0.62),
        ]

        // 五级鲜明面积层次（1 大主焦 : 0.45 中次焦 : 0.22 小点缀 : 0.11 迷你飞斑 + 3 档零星微滴）

        // 【L1 主焦·大号】左下腹偏外：高亮喷射黄（0.095h，唯一视觉大斑，垂流+斜甩动势鲜明）
        drawOrganicInkSplash(
            ctx: ctx,
            origin: CGPoint(x: -0.225 * w, y: 0.285 * h),
            scale: h * 0.095,
            angleDeg: 14.0,
            stretchX: 1.04,
            contour: contourPuddleDrip,
            drops: [
                ( 1.78,  1.62, 0.21, 0.14,  42.0),
                ( 2.16,  1.86, 0.12, 0.09,  40.0),
                (-1.52,  0.94, 0.16, 0.12, -32.0),
                ( 0.04, -2.00, 0.15, 0.19,  86.0),
            ],
            highlightArc: [(-0.46, 0.18), (-0.06, 0.44), (0.38, 0.34)],
            baseHex: "#FFE600",
            hiHex: "#FFFBA6",
            shadeHex: "#D49200",
            glossPulse: glossPulse
        )

        // 【L2 次焦·中号】中偏右腰线附近：电光蓝紫（0.064h，面积约为主角的 45%，明显退一档次）
        drawOrganicInkSplash(
            ctx: ctx,
            origin: CGPoint(x: 0.085 * w, y: 0.505 * h),
            scale: h * 0.064,
            angleDeg: -26.0,
            stretchX: 1.08,
            contour: contourWhipArc,
            drops: [
                ( 1.76,  1.32, 0.20, 0.14,  34.0),
                ( 2.12,  1.52, 0.12, 0.09,  32.0),
                (-1.32, -1.16, 0.15, 0.13,  48.0),
            ],
            highlightArc: [(-0.50, 0.16), (-0.04, 0.38), (0.42, 0.18)],
            baseHex: "#7A42FF",
            hiHex: "#C5A8FF",
            shadeHex: "#4317B5",
            glossPulse: glossPulse
        )

        // 【L3 点缀·小号】右下偏内：荧光魔药青柠绿（0.045h，面积约为主角的 22%，轻巧圆润小垂滴）
        drawOrganicInkSplash(
            ctx: ctx,
            origin: CGPoint(x: 0.235 * w, y: 0.240 * h),
            scale: h * 0.045,
            angleDeg: 10.0,
            stretchX: 1.02,
            contour: contourRoundBlob,
            drops: [
                ( 1.62,  0.56, 0.20, 0.14,  18.0),
                ( 0.28, -1.78, 0.15, 0.18,  84.0),
            ],
            highlightArc: [(-0.38, 0.24), (0.04, 0.44), (0.42, 0.24)],
            baseHex: "#1EF578",
            hiHex: "#B8FFD6",
            shadeHex: "#009942",
            glossPulse: glossPulse
        )

        // 【L4 迷你·极小斑】左上肩偏外：霓虹洋红（0.032h，面积约为主角的 11%，精致小飞滴点睛）
        drawOrganicInkSplash(
            ctx: ctx,
            origin: CGPoint(x: -0.215 * w, y: 0.595 * h),
            scale: h * 0.032,
            angleDeg: -16.0,
            stretchX: 1.06,
            contour: contourMiniSplash,
            drops: [
                ( 1.68,  1.06, 0.24, 0.16,  32.0),
                (-1.26, -0.34, 0.16, 0.13, -14.0),
            ],
            highlightArc: [(-0.34, 0.18), (0.04, 0.36), (0.36, 0.16)],
            baseHex: "#FF3488",
            hiHex: "#FFB0D3",
            shadeHex: "#B00F54",
            glossPulse: glossPulse
        )

        // 【L5 微雾·三档散滴】全罐腹随机错落的 12 颗大/中/极小彩色飞珠，彻底拉开视觉呼吸与层次
        drawScatterMicroDrops(ctx: ctx, w: w, h: h, glossPulse: glossPulse)

        ctx.restoreGState()
    }

    // MARK: - 07_autumn_witch: 地上躺着的 2 个清晰放大版、东倒西歪的坏南瓜灯

    static func drawBrokenGroundPumpkins(
        ctx: CGContext,
        pumpkinImage: CGImage?,
        potCenterX: CGFloat,
        potBaseY: CGFloat,
        w: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        struct BrokenSpec {
            let offsetX: CGFloat     // 相对锅中心的水平位移
            let offsetY: CGFloat     // 相对锅底的微小前后深度偏移
            let size: CGFloat        // 放大且鲜明一大一小（20.4 / 14.0）
            let tiltDeg: CGFloat     // 东倒西歪的大倾角
            let squashY: CGFloat     // 极轻微贴地压扁（保留清晰锐利手绘细节）
            let hasMissingChip: Bool // 是否有崩缺口与地上碎瓜皮
            let hasSmoke: Bool       // 是否飘出一缕坏灯残烟
            let glitchFlicker: Bool  // 坏灯泡式偶发接触不良微闪
            let tintAlpha: CGFloat   // 极轻微暗沉（保留鲜明橙色与清晰五官）
        }

        // 2 个放大清晰、反向东倒西歪的地上南瓜灯（左大向左栽倒、右小向右翻倒）
        let specs: [BrokenSpec] = [
            // 大号：紧挨罐子左下脚，放大至 20.4pt、向左大幅栽倒、自然崩缺小口+清晰切面+落碎皮+淡灰焦烟
            BrokenSpec(
                offsetX: -w * 0.60,
                offsetY: -0.2,
                size: 20.4,
                tiltDeg: -62.0,
                squashY: 0.95,
                hasMissingChip: true,
                hasSmoke: true,
                glitchFlicker: false,
                tintAlpha: 0.09
            ),
            // 小号：靠在罐子右下脚，放大至 14.0pt、向右彻底歪翻仰躺、自然裂纹熄灯 + 偶发微闪
            BrokenSpec(
                offsetX: w * 0.50,
                offsetY: 0.0,
                size: 14.0,
                tiltDeg: 112.0,
                squashY: 0.93,
                hasMissingChip: false,
                hasSmoke: false,
                glitchFlicker: true,
                tintAlpha: 0.11
            ),
        ]

        let pAspect: CGFloat = {
            if let cg = pumpkinImage, cg.height > 0 {
                return CGFloat(cg.width) / CGFloat(cg.height)
            }
            return 145.0 / 154.0
        }()

        for (idx, sp) in specs.enumerated() {
            let ph = sp.size
            let pw = ph * pAspect
            let groundY = potBaseY + sp.offsetY
            let cx = potCenterX + sp.offsetX
            let cy = groundY + ph * sp.squashY * 0.45

            // 1. 地面接触暗阴影椭圆（干净收敛）
            ctx.saveGState()
            let shW = pw * 0.96
            let shH = max(2.4, ph * 0.18)
            ctx.setFillColor(NSColor(calibratedRed: 0.08, green: 0.05, blue: 0.12, alpha: 0.38).cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - shW * 0.5, y: groundY - shH * 0.22, width: shW, height: shH))
            ctx.restoreGState()

            // 2. 清晰东倒西歪南瓜本体
            ctx.saveGState()
            ctx.translateBy(x: cx, y: cy)
            ctx.scaleBy(x: 1.0, y: sp.squashY)
            ctx.rotate(by: sp.tiltDeg * .pi / 180.0)

            let drawRect = CGRect(x: -pw * 0.5, y: -ph * 0.5, width: pw, height: ph)

            ctx.beginTransparencyLayer(in: drawRect.insetBy(dx: -4.0, dy: -4.0), auxiliaryInfo: nil)

            // 大号右上肩小块自然崩缺（小而精巧，不破坏南瓜圆润主轮廓与五官）
            let chipEdgePts: [CGPoint] = [
                CGPoint(x: pw * 0.22, y: ph * 0.46),
                CGPoint(x: pw * 0.27, y: ph * 0.31),
                CGPoint(x: pw * 0.36, y: ph * 0.32),
                CGPoint(x: pw * 0.42, y: ph * 0.20),
                CGPoint(x: pw * 0.51, y: ph * 0.16),
            ]
            if sp.hasMissingChip {
                let clipPath = CGMutablePath()
                clipPath.addRect(drawRect.insetBy(dx: -3.0, dy: -3.0))
                let chip = CGMutablePath()
                chip.move(to: CGPoint(x: pw * 0.22, y: ph * 0.54))
                for pt in chipEdgePts { chip.addLine(to: pt) }
                chip.addLine(to: CGPoint(x: pw * 0.55, y: ph * 0.16))
                chip.addLine(to: CGPoint(x: pw * 0.55, y: ph * 0.54))
                chip.closeSubpath()
                clipPath.addPath(chip)
                ctx.addPath(clipPath)
                ctx.clip(using: .evenOdd)
            }

            // 2A. 绘制同款高清手绘小南瓜底图（保留清晰瓜瓣与手绘深棕描边）
            if let cg = pumpkinImage {
                ctx.interpolationQuality = .high
                ctx.draw(cg, in: drawRect)
            } else {
                ctx.setFillColor(NSColor.fromHex("#D97426").cgColor)
                ctx.fillEllipse(in: drawRect.insetBy(dx: 0.5, dy: 0.5))
            }

            // 2B. 极轻度熄灯阴影（保留清晰雕刻三角眼与锯齿嘴轮廓）
            ctx.saveGState()
            ctx.setBlendMode(.sourceAtop)
            ctx.setFillColor(NSColor(calibratedRed: 0.22, green: 0.11, blue: 0.06, alpha: sp.tintAlpha).cgColor)
            ctx.fill(drawRect)

            let dimHole = NSColor(calibratedRed: 0.20, green: 0.09, blue: 0.05, alpha: 0.52).cgColor
            func fillEyeTriangle(cx ex: CGFloat, cy ey: CGFloat, hw: CGFloat, hh: CGFloat, color: CGColor) {
                ctx.setFillColor(color)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: ex, y: ey + hh))
                ctx.addLine(to: CGPoint(x: ex - hw, y: ey - hh * 0.72))
                ctx.addLine(to: CGPoint(x: ex + hw, y: ey - hh * 0.72))
                ctx.closePath()
                ctx.fillPath()
            }
            fillEyeTriangle(cx: -pw * 0.21, cy: -ph * 0.01, hw: pw * 0.095, hh: ph * 0.085, color: dimHole)

            var rightEyeGlitch: CGFloat = 0.0
            if sp.glitchFlicker {
                let gCycle = phaseTime.truncatingRemainder(dividingBy: 3.4)
                if (gCycle > 2.55 && gCycle < 2.68) || (gCycle > 2.75 && gCycle < 2.85) {
                    rightEyeGlitch = (level == .red ? 0.92 : 0.76)
                }
            }
            if rightEyeGlitch > 0.05 {
                fillEyeTriangle(
                    cx: pw * 0.20,
                    cy: -ph * 0.01,
                    hw: pw * 0.10,
                    hh: ph * 0.09,
                    color: NSColor.fromHex("#FFE066", alpha: rightEyeGlitch).cgColor
                )
            } else {
                fillEyeTriangle(cx: pw * 0.20, cy: -ph * 0.01, hw: pw * 0.095, hh: ph * 0.085, color: dimHole)
            }

            ctx.setFillColor(NSColor(calibratedRed: 0.22, green: 0.09, blue: 0.05, alpha: 0.34).cgColor)
            ctx.fillEllipse(in: CGRect(x: -pw * 0.25, y: -ph * 0.33, width: pw * 0.50, height: ph * 0.14))

            // 2C. 细腻柔和的自然龟裂纹（仅大号边缘点缀极细短裂纹，右小号保持干净手绘质感）
            if idx == 0 {
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                let crackPts: [CGPoint] = [
                    CGPoint(x: pw * 0.30, y: ph * 0.28),
                    CGPoint(x: pw * 0.22, y: ph * 0.18),
                    CGPoint(x: pw * 0.24, y: ph * 0.09),
                ]
                ctx.setStrokeColor(NSColor.fromHex("#FFE3AD", alpha: 0.48).cgColor)
                ctx.setLineWidth(0.45)
                ctx.beginPath()
                for (ci, pt) in crackPts.enumerated() {
                    let shifted = CGPoint(x: pt.x + 0.25, y: pt.y - 0.20)
                    if ci == 0 { ctx.move(to: shifted) } else { ctx.addLine(to: shifted) }
                }
                ctx.strokePath()

                ctx.setStrokeColor(NSColor(calibratedRed: 0.30, green: 0.12, blue: 0.05, alpha: 0.56).cgColor)
                ctx.setLineWidth(0.42)
                ctx.beginPath()
                for (ci, pt) in crackPts.enumerated() {
                    if ci == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
                }
                ctx.strokePath()
            }

            if sp.hasMissingChip {
                ctx.setStrokeColor(NSColor.fromHex("#FFE0A3", alpha: 0.72).cgColor)
                ctx.setLineWidth(0.65)
                ctx.beginPath()
                for (ci, pt) in chipEdgePts.enumerated() {
                    let inset = CGPoint(x: pt.x - 0.26, y: pt.y - 0.26)
                    if ci == 0 { ctx.move(to: inset) } else { ctx.addLine(to: inset) }
                }
                ctx.strokePath()
            }
            ctx.restoreGState()

            ctx.endTransparencyLayer()
            ctx.restoreGState()

            // 3. 大号崩缺掉落在旁边地面上的两粒柔和圆润小瓜皮碎屑（告别生硬硬黑框尖三角）
            if sp.hasMissingChip {
                let crumbs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (cx + pw * 0.42, groundY + 1.1, 1.55, 0.95, 0.24),
                    (cx + pw * 0.26, groundY + 0.6, 1.05, 0.72, -0.35),
                ]
                for (sx, sy, rx, ry, rot) in crumbs {
                    ctx.saveGState()
                    ctx.translateBy(x: sx, y: sy)
                    ctx.rotate(by: rot)
                    let r = CGRect(x: -rx, y: -ry, width: rx * 2.0, height: ry * 2.0)
                    ctx.setFillColor(NSColor.fromHex("#E67B24", alpha: 0.92).cgColor)
                    ctx.setStrokeColor(NSColor.fromHex("#4D230E", alpha: 0.55).cgColor)
                    ctx.setLineWidth(0.38)
                    ctx.fillEllipse(in: r)
                    ctx.strokeEllipse(in: r)
                    ctx.restoreGState()
                }
            }

            // 4. 大号坏南瓜裂口缓缓飘起的一缕轻盈淡灰焦烟
            if sp.hasSmoke {
                let st = (phaseTime * 0.48 + 0.2).truncatingRemainder(dividingBy: 1.0)
                let sAlpha = sin(st * .pi) * 0.38
                if sAlpha > 0.04 {
                    let sx0 = cx + 1.6
                    let sy0 = cy + ph * 0.34 + st * 2.0
                    let rise: CGFloat = 7.5 + st * 6.5
                    let sway = sin(phaseTime * 2.4 + st * 4.2) * 2.2
                    ctx.saveGState()
                    ctx.setStrokeColor(NSColor(calibratedWhite: 0.80, alpha: sAlpha).cgColor)
                    ctx.setLineWidth(1.0 - 0.38 * st)
                    ctx.setLineCap(.round)
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: sx0, y: sy0))
                    ctx.addCurve(
                        to: CGPoint(x: sx0 + sway, y: sy0 + rise),
                        control1: CGPoint(x: sx0 - 1.8, y: sy0 + rise * 0.38),
                        control2: CGPoint(x: sx0 + 2.0 + sway * 0.5, y: sy0 + rise * 0.72)
                    )
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }
        }
    }
}
