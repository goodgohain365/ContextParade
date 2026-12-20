import AppKit
import Foundation

struct LimbLayerConfig: Codable {
    let sprite: String
    let pivotX: CGFloat
    let pivotY: CGFloat
    let swingMinDegrees: CGFloat
    let swingMaxDegrees: CGFloat
    let phaseOffset: CGFloat?
    let inFront: Bool?
    let speedMultiplier: CGFloat?
    let syncWithTail: Bool?
    let scalePulse: CGFloat?
}

struct SkinConfig: Codable {
    let id: String
    let name: String
    let nameEn: String?
    let months: [Int]
    let sprite: String
    let spriteHeight: CGFloat
    let flipX: Bool
    let bobAmplitude: CGFloat
    let bobSpeed: CGFloat
    let tiltDegrees: CGFloat
    let railColors: [String]
    let trailColors: [String]
    let burstColors: [String]
    let poleCapStyle: String
    let noseGlow: Bool
    let redBadgeText: String
    let redBadgeTextEn: String?
    let yellowHintText: String
    let yellowHintTextEn: String?
    let menuIcon: String?
    let trailStyle: String?
    let goalStyle: String?
    let goalSprite: String?
    let goalHeight: CGFloat?
    let tailSprite: String?
    let tailInFront: Bool?
    let tailPivotX: CGFloat?
    let tailPivotY: CGFloat?
    let tailCloneOffsetsX: [CGFloat]?
    let tailSwingDegrees: CGFloat?
    let tailSwingSpeed: CGFloat?
    let tailFlapMode: String?
    let frontWingSprite: String?
    let frontWingPivotX: CGFloat?
    let frontWingPivotY: CGFloat?
    let abdomenSprite: String?
    let abdomenPivotX: CGFloat?
    let abdomenPivotY: CGFloat?
    let abdomenDipDegrees: CGFloat?
    let abdomenDipPeriod: CGFloat?
    let flightLiftY: CGFloat?
    let mountSprite: String?
    let mountBobScale: CGFloat?
    let mountTiltScale: CGFloat?
    let limbLayers: [LimbLayerConfig]?
    let runCycleSpeed: CGFloat?

    var resolvedMenuIcon: String { menuIcon ?? (id == "02_spring_festival" ? "🏮" : "🎅") }
    var resolvedTrailStyle: String { trailStyle ?? (id == "02_spring_festival" ? "coins" : "stardust") }
    var resolvedGoalStyle: String { goalStyle ?? (id == "02_spring_festival" ? "treasure_bowl" : "christmas_tree") }
    var resolvedGoalHeight: CGFloat { goalHeight ?? 42.0 }

    var localizedName: String {
        L10n.isChinese ? name : (nameEn ?? name)
    }

    var localizedRedBadgeText: String {
        if L10n.isChinese { return redBadgeText }
        if let en = redBadgeTextEn, !en.isEmpty { return en }
        return redBadgeText == "换新对话" ? "New Chat" : redBadgeText
    }

    var localizedYellowHintText: String {
        if L10n.isChinese { return yellowHintText }
        if let en = yellowHintTextEn, !en.isEmpty { return en }
        return yellowHintText == "可 /compact" ? "/compact" : yellowHintText
    }

    static func load(from dir: URL) -> LoadedSkin {
        let jsonURL = dir.appendingPathComponent("skin.json")
        let fallback = SkinConfig(
            id: "01_christmas",
            name: "12月 · 圣诞老人驯鹿雪橇",
            nameEn: "Dec · Santa & Reindeer Sleigh",
            months: [12],
            sprite: "sprite.png",
            spriteHeight: 39,
            flipX: false,
            bobAmplitude: 1.4,
            bobSpeed: 5.5,
            tiltDegrees: 2.1,
            railColors: ["#78C2F0", "#BCE6FF", "#F0F9FF"],
            trailColors: ["#FFE57F", "#80D8FF", "#FFFFFF", "#FF8A80"],
            burstColors: ["#FF5252", "#FFD740", "#69F0AE", "#40C4FF", "#FF80AB"],
            poleCapStyle: "snow",
            noseGlow: true,
            redBadgeText: "换新对话",
            redBadgeTextEn: "New Chat",
            yellowHintText: "可 /compact",
            yellowHintTextEn: "/compact",
            menuIcon: "🎅",
            trailStyle: "stardust",
            goalStyle: "christmas_tree",
            goalSprite: nil,
            goalHeight: nil,
            tailSprite: nil,
            tailInFront: nil,
            tailPivotX: nil,
            tailPivotY: nil,
            tailCloneOffsetsX: nil,
            tailSwingDegrees: nil,
            tailSwingSpeed: nil,
            tailFlapMode: nil,
            frontWingSprite: nil,
            frontWingPivotX: nil,
            frontWingPivotY: nil,
            abdomenSprite: nil,
            abdomenPivotX: nil,
            abdomenPivotY: nil,
            abdomenDipDegrees: nil,
            abdomenDipPeriod: nil,
            flightLiftY: nil,
            mountSprite: nil,
            mountBobScale: nil,
            mountTiltScale: nil,
            limbLayers: nil,
            runCycleSpeed: nil
        )
        let cfg: SkinConfig
        if let data = try? Data(contentsOf: jsonURL),
           let decoded = try? JSONDecoder().decode(SkinConfig.self, from: data) {
            cfg = decoded
        } else {
            cfg = fallback
        }
        let spriteURL = dir.appendingPathComponent(cfg.sprite)
        let img = NSImage(contentsOf: spriteURL)
        let goalImg: NSImage? = cfg.goalSprite.flatMap { NSImage(contentsOf: dir.appendingPathComponent($0)) }
        let tailImg: NSImage? = cfg.tailSprite.flatMap { NSImage(contentsOf: dir.appendingPathComponent($0)) }
        let frontWingImg: NSImage? = cfg.frontWingSprite.flatMap { NSImage(contentsOf: dir.appendingPathComponent($0)) }
        let abdomenImg: NSImage? = cfg.abdomenSprite.flatMap { NSImage(contentsOf: dir.appendingPathComponent($0)) }
        let mountImg: NSImage? = cfg.mountSprite.flatMap { NSImage(contentsOf: dir.appendingPathComponent($0)) }
        let limbImgs: [NSImage?] = (cfg.limbLayers ?? []).map {
            NSImage(contentsOf: dir.appendingPathComponent($0.sprite))
        }
        return LoadedSkin(
            config: cfg,
            sprite: img,
            goalSprite: goalImg,
            tailSprite: tailImg,
            frontWingSprite: frontWingImg,
            abdomenSprite: abdomenImg,
            mountSprite: mountImg,
            limbSprites: limbImgs,
            directory: dir
        )
    }
}

enum TrafficLevel: Int {
    case green = 0
    case yellow = 1
    case red = 2
}

struct ContextStatus {
    var progress: CGFloat = 0.0
    var steps: Int = 0
    var tokens: Int = 0
    var fileBytes: Int64 = 0
    var convId: String = ""
    var convTitle: String = ""
    var level: TrafficLevel = .green
}

enum PositionMode: String {
    case attach = "attach"       // 贴附 Antigravity 窗口
    case floating = "floating"   // 桌面底部自由悬浮
}

enum DataSourceKind: String {
    case antigravity = "antigravity"
    case jsonFile = "json_file"
}

final class HudPrefs {
    private let d: UserDefaults = {
        let suite = UserDefaults(suiteName: AppPaths.prefsSuiteName) ?? .standard
        // 一次性迁移旧 ContextSledHUD 偏好（仅补齐缺失键，不覆盖新值）
        if !suite.bool(forKey: "migrated_legacy_v1") {
            if let legacy = UserDefaults.standard.persistentDomain(forName: AppPaths.legacyDefaultsDomain) {
                for (k, v) in legacy where k.hasPrefix("hud_") && suite.object(forKey: k) == nil {
                    suite.set(v, forKey: k)
                }
            }
            suite.set(true, forKey: "migrated_legacy_v1")
        }
        return suite
    }()

    var positionMode: PositionMode {
        get { PositionMode(rawValue: d.string(forKey: "hud_positionMode") ?? "") ?? .attach }
        set { d.set(newValue.rawValue, forKey: "hud_positionMode") }
    }
    var dataSource: DataSourceKind {
        get { DataSourceKind(rawValue: d.string(forKey: "hud_dataSource") ?? "") ?? .antigravity }
        set { d.set(newValue.rawValue, forKey: "hud_dataSource") }
    }
    var floatOffsetX: CGFloat {
        get { CGFloat(d.double(forKey: "hud_floatOffsetX")) }
        set { d.set(Double(newValue), forKey: "hud_floatOffsetX") }
    }
    var floatOffsetBottom: CGFloat {
        get { d.object(forKey: "hud_floatOffsetBottom") != nil ? CGFloat(d.double(forKey: "hud_floatOffsetBottom")) : 16.0 }
        set { d.set(Double(newValue), forKey: "hud_floatOffsetBottom") }
    }

    var offsetX: CGFloat {
        get { d.object(forKey: "hud_offsetX") != nil ? CGFloat(d.double(forKey: "hud_offsetX")) : 120.0 }
        set { d.set(Double(newValue), forKey: "hud_offsetX") }
    }
    var offsetFromBottom: CGFloat {
        get { d.object(forKey: "hud_offsetBottom") != nil ? CGFloat(d.double(forKey: "hud_offsetBottom")) : 129.0 }
        set { d.set(Double(newValue), forKey: "hud_offsetBottom") }
    }
    var barWidth: CGFloat {
        get { d.object(forKey: "hud_barWidth") != nil ? CGFloat(d.double(forKey: "hud_barWidth")) : 620.0 }
        set { d.set(Double(newValue), forKey: "hud_barWidth") }
    }
    var followOnlyWhenActive: Bool {
        get { d.object(forKey: "hud_followActive") != nil ? d.bool(forKey: "hud_followActive") : true }
        set { d.set(newValue, forKey: "hud_followActive") }
    }
    var hideWhileWindowMoves: Bool {
        get { d.object(forKey: "hud_hideWhileWindowMoves") != nil ? d.bool(forKey: "hud_hideWhileWindowMoves") : true }
        set { d.set(newValue, forKey: "hud_hideWhileWindowMoves") }
    }
    var fadeOnMouseHover: Bool {
        get { d.object(forKey: "hud_fadeOnMouseHover") != nil ? d.bool(forKey: "hud_fadeOnMouseHover") : true }
        set { d.set(newValue, forKey: "hud_fadeOnMouseHover") }
    }
    var quitWithAntigravity: Bool {
        get { d.object(forKey: "hud_quitWithAntigravity") != nil ? d.bool(forKey: "hud_quitWithAntigravity") : false }
        set { d.set(newValue, forKey: "hud_quitWithAntigravity") }
    }
    var skinSelectionMode: String {
        get { d.string(forKey: "hud_skinSelectionMode") ?? "auto" }
        set { d.set(newValue, forKey: "hud_skinSelectionMode") }
    }
    var language: AppLanguage {
        get { AppLanguage(rawValue: d.string(forKey: "hud_language") ?? "") ?? .system }
        set { d.set(newValue.rawValue, forKey: "hud_language") }
    }
    func reset() {
        offsetX = 120.0
        offsetFromBottom = 129.0
        barWidth = 620.0
        floatOffsetX = 0.0
        floatOffsetBottom = 16.0
    }
}

extension NSColor {
    static func fromHex(_ hex: String, alpha: CGFloat = 1.0) -> NSColor {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: s).scanHexInt64(&rgb)
        return NSColor(
            calibratedRed: CGFloat((rgb >> 16) & 0xFF) / 255.0,
            green: CGFloat((rgb >> 8) & 0xFF) / 255.0,
            blue: CGFloat(rgb & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}
