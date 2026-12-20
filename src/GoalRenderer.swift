import AppKit
import CoreGraphics
import Foundation

enum GoalRenderer {
    static func drawTrail(
        ctx: CGContext,
        skin: SkinConfig,
        trailColors: [NSColor],
        sleighLeft: CGFloat,
        trackX0: CGFloat,
        baseY: CGFloat,
        phaseTime: CGFloat
    ) {
        switch skin.resolvedTrailStyle {
        case "coins":
            drawSpringCoinsTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        case "sakura_petals":
            drawSakuraPetalTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        case "water_ripples":
            drawDragonBoatWaterTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        case "lotus_dewdrops":
            drawDragonflyTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        case "osmanthus_moon":
            drawOsmanthusMoonTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        case "witch_magic":
            drawWitchMagicTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        case "steam_train":
            drawTrainTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        default:
            drawStardustTrail(
                ctx: ctx,
                trailColors: trailColors,
                sleighLeft: sleighLeft,
                trackX0: trackX0,
                baseY: baseY,
                phaseTime: phaseTime
            )
        }
    }

    static func drawRunnerUnderlay(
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
        switch skin.resolvedTrailStyle {
        case "water_ripples":
            drawDragonBoatWaveUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime
            )
        case "coins":
            // 02_spring_festival 财神骑锦鲤沿用龙舟同款船底双层滚动波浪（贴合鱼腹与胸鳍宽度）
            drawDragonBoatWaveUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime,
                xStartFrac: 0.10,
                xEndFrac: 0.98,
                crestBaseOffset: 5.6
            )
        case "sakura_petals":
            // 03_spring_sakura 小猫单车底层顺时针滚动轮辐（自然位于链条护罩与前叉之后）
            drawSakuraWheelsUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                tiltDeg: tiltDeg,
                tailPhase: tailPhase
            )
        case "stardust":
            // 01_christmas 圣诞雪橇底层雪毯与双轨滑雪痕
            drawChristmasSnowUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase
            )
        case "lotus_dewdrops":
            // 05_summer_dragonfly 蜻蜓点水触水同心涟漪（与尾部下弯点水严格同相）
            drawDragonflyUnderlay(
                ctx: ctx,
                skin: skin,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime
            )
        case "osmanthus_moon":
            // 06_mid_autumn 玉兔踏祥云底月华紫金流云光晕与流云气丝
            drawMidAutumnCloudUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime
            )
        case "witch_magic":
            // 07_autumn_witch 扫帚底悬空魔力紫金柔光与飞行气流风线
            drawWitchMagicUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime
            )
        case "steam_train":
            // 08_steam_train 复古彩虹小火车底层 5 轮等线速顺时针滚转辐条与贴地铁轨枕木光痕
            drawTrainWheelsUnderlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                tiltDeg: tiltDeg,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase,
                phaseTime: phaseTime
            )
        default:
            break
        }
    }

    static func drawRunnerOverlay(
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
        switch skin.resolvedTrailStyle {
        case "water_ripples":
            drawDragonBoatWaveOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime
            )
        case "coins":
            // 02_spring_festival 锦鲤前景碧白翻涌浪花、尾鳍/胸鳍拨水小水花与鱼头破浪卷花
            drawDragonBoatWaveOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime,
                xStartFrac: 0.13,
                xEndFrac: 0.99,
                crestBaseHeight: 4.7,
                splashXs: [0.24, 0.45, 0.72],
                bowXFrac: 0.92
            )
        case "sakura_petals":
            // 03_spring_sakura 轮胎外壁顺时针滚动反光弧与轮下轻风线
            drawSakuraWheelsOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                tiltDeg: tiltDeg,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase,
                phaseTime: phaseTime
            )
        case "stardust":
            // 01_christmas 圣诞雪橇前景薄雪脊、翘角破雪卷浪、尾喷碎雪粉与驯鹿蹬蹄飞雪
            drawChristmasSnowOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase,
                phaseTime: phaseTime
            )
        case "lotus_dewdrops":
            // 05_summer_dragonfly 尾尖触水跃起小水珠与翼缘轻晶光
            drawDragonflyOverlay(
                ctx: ctx,
                skin: skin,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                tiltDeg: tiltDeg,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase,
                phaseTime: phaseTime
            )
        case "osmanthus_moon":
            // 06_mid_autumn 祥云尾梢轻逸小云泡与月桂金星点
            drawMidAutumnCloudOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                swimEnergy: swimEnergy,
                phaseTime: phaseTime
            )
        case "witch_magic":
            // 07_autumn_witch 扫帚尾端联动星火微粒 + 扫帚前端小猫随风炸毛毛刺
            drawWitchMagicOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                tiltDeg: tiltDeg,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase,
                phaseTime: phaseTime
            )
        case "steam_train":
            // 08_steam_train 双驱动轮曲柄连杆 + 前大灯暖金柔光锥 + 烟囱节奏彩虹蒸汽云
            drawTrainOverlay(
                ctx: ctx,
                x: x,
                y: y,
                w: w,
                h: h,
                baseY: baseY,
                tiltDeg: tiltDeg,
                swimEnergy: swimEnergy,
                tailPhase: tailPhase,
                phaseTime: phaseTime
            )
        default:
            break
        }
    }

    static func drawGoal(
        ctx: CGContext,
        skin: SkinConfig,
        goalSprite: CGImage?,
        skinDirectory: URL? = nil,
        centerX: CGFloat,
        baseY: CGFloat,
        level: TrafficLevel,
        phaseTime: CGFloat
    ) {
        switch skin.resolvedGoalStyle {
        case "treasure_bowl", "lantern_fu":
            drawSpringTreasureBowl(
                ctx: ctx,
                goalSprite: goalSprite,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        case "sakura_tree":
            drawSakuraTreeGoal(
                ctx: ctx,
                goalSprite: goalSprite,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        case "dragon_boat_flag":
            drawDragonBoatGoal(
                ctx: ctx,
                goalSprite: goalSprite,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        case "lotus_pond":
            drawLotusPondGoal(
                ctx: ctx,
                goalSprite: goalSprite,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        case "mid_autumn_moon":
            drawMidAutumnMoonGoal(
                ctx: ctx,
                goalSprite: goalSprite,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        case "pumpkin_lantern":
            drawPumpkinLanternGoal(
                ctx: ctx,
                goalSprite: goalSprite,
                skinDirectory: skinDirectory,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        case "train_station":
            drawTrainStationGoal(
                ctx: ctx,
                goalSprite: goalSprite,
                goalHeight: skin.resolvedGoalHeight,
                centerX: centerX,
                baseY: baseY,
                level: level,
                phaseTime: phaseTime
            )
        default:
            drawChristmasTree(ctx: ctx, centerX: centerX, baseY: baseY, level: level, phaseTime: phaseTime)
        }
    }

    static func drawCelebration(
        ctx: CGContext,
        skin: SkinConfig,
        goalX: CGFloat,
        runnerX: CGFloat,
        baseY: CGFloat,
        celebrationTime: CGFloat,
        phaseTime: CGFloat
    ) {
        switch skin.resolvedGoalStyle {
        case "treasure_bowl", "lantern_fu":
            drawSpringFireworks(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        case "sakura_tree":
            drawSakuraRainCelebration(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        case "dragon_boat_flag":
            drawDragonBoatCelebration(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        case "lotus_pond":
            drawLotusPondCelebration(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        case "mid_autumn_moon":
            drawMidAutumnCelebration(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        case "pumpkin_lantern":
            drawWitchCelebration(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        case "train_station":
            drawTrainCelebration(ctx: ctx, goalX: goalX, runnerX: runnerX, baseY: baseY, celebrationTime: celebrationTime, phaseTime: phaseTime)
        default:
            drawChristmasFireworksAndGifts(
                ctx: ctx,
                treeX: goalX,
                sleighX: runnerX,
                baseY: baseY,
                celebrationTime: celebrationTime,
                phaseTime: phaseTime
            )
        }
    }

    // MARK: - Shared Primitive Helpers

    static func drawRadialBursts(
        ctx: CGContext,
        bursts: [(CGFloat, CGFloat, CGFloat, CGFloat, [NSColor])],
        celebrationTime: CGFloat,
        loopDur: CGFloat
    ) {
        for (bx, by, delay, maxR, pal) in bursts {
            let raw = celebrationTime - delay * loopDur
            if raw < 0 { continue }
            let lt = raw.truncatingRemainder(dividingBy: loopDur) / loopDur
            let exp = 1.0 - pow(1.0 - lt, 3.0)
            let fade = max(0.0, 1.0 - max(0.0, (lt - 0.35) / 0.65))

            if lt < 0.24 {
                let fa = 0.85 * (1.0 - lt / 0.24)
                let fr = 7.0 * (1.0 - lt / 0.24) + 2.0
                ctx.saveGState()
                ctx.setFillColor(NSColor(calibratedRed: 1.0, green: 0.98, blue: 0.82, alpha: fa).cgColor)
                ctx.fillEllipse(in: CGRect(x: bx - fr, y: by - fr, width: fr * 2, height: fr * 2))
                ctx.restoreGState()
            }

            let spokes = 12
            for k in 0..<spokes {
                let ang = (2.0 * .pi * CGFloat(k) / CGFloat(spokes)) + delay * 2.5
                let rNow = exp * maxR * (k % 2 == 0 ? 1.0 : 0.74)
                let rPrev = max(0.0, rNow - 7.5 * fade)
                let grav = (lt * lt) * 9.0
                let x1 = bx + cos(ang) * rNow
                let y1 = by + sin(ang) * rNow - grav
                let x0 = bx + cos(ang) * rPrev
                let y0 = by + sin(ang) * rPrev - grav * 0.7
                let col = pal[k % pal.count]

                ctx.saveGState()
                ctx.setStrokeColor(col.withAlphaComponent(0.75 * fade).cgColor)
                ctx.setLineWidth(1.4)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: x0, y: y0))
                ctx.addLine(to: CGPoint(x: x1, y: y1))
                ctx.strokePath()

                ctx.setFillColor(col.withAlphaComponent(0.95 * fade).cgColor)
                if k % 2 == 0 {
                    drawStar4(ctx: ctx, cx: x1, cy: y1, r: 2.8 * fade + 0.8)
                } else {
                    let pr = 1.8 * fade + 0.6
                    ctx.fillEllipse(in: CGRect(x: x1 - pr, y: y1 - pr, width: pr * 2, height: pr * 2))
                }
                ctx.restoreGState()
            }
        }
    }

    static func drawGiftBox(ctx: CGContext, cx: CGFloat, cy: CGFloat, size: CGFloat, angleDeg: CGFloat, boxCol: NSColor, ribbonCol: NSColor, alpha: CGFloat) {
        guard alpha > 0.04 else { return }
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angleDeg * .pi / 180.0)
        let half = size / 2.0
        let rect = CGRect(x: -half, y: -half, width: size, height: size)
        let box = NSBezierPath(roundedRect: rect, xRadius: 1.6, yRadius: 1.6)
        boxCol.withAlphaComponent(alpha).setFill()
        box.fill()
        NSColor.white.withAlphaComponent(alpha * 0.55).setStroke()
        box.lineWidth = 0.7
        box.stroke()
        ribbonCol.withAlphaComponent(alpha).setFill()
        ctx.fill(CGRect(x: -1.1, y: -half, width: 2.2, height: size))
        ctx.fill(CGRect(x: -half, y: -1.1, width: size, height: 2.2))
        ctx.restoreGState()
    }

    static func drawStar5(ctx: CGContext, cx: CGFloat, cy: CGFloat, rOuter: CGFloat, rInner: CGFloat, color: NSColor) {
        ctx.saveGState()
        ctx.setFillColor(color.cgColor)
        ctx.beginPath()
        for k in 0..<10 {
            let ang = .pi / 2.0 + CGFloat(k) * .pi / 5.0
            let r = (k % 2 == 0) ? rOuter : rInner
            let pt = CGPoint(x: cx + cos(ang) * r, y: cy + sin(ang) * r)
            if k == 0 { ctx.move(to: pt) } else { ctx.addLine(to: pt) }
        }
        ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()
    }

    static func drawStar4(ctx: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat) {
        let inner = r * 0.28
        ctx.beginPath()
        ctx.move(to: CGPoint(x: cx, y: cy + r))
        ctx.addLine(to: CGPoint(x: cx + inner, y: cy + inner))
        ctx.addLine(to: CGPoint(x: cx + r, y: cy))
        ctx.addLine(to: CGPoint(x: cx + inner, y: cy - inner))
        ctx.addLine(to: CGPoint(x: cx, y: cy - r))
        ctx.addLine(to: CGPoint(x: cx - inner, y: cy - inner))
        ctx.addLine(to: CGPoint(x: cx - r, y: cy))
        ctx.addLine(to: CGPoint(x: cx - inner, y: cy + inner))
        ctx.closePath()
        ctx.fillPath()
    }
}
