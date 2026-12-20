import AppKit
import Foundation

struct LoadedSkin {
    let config: SkinConfig
    let sprite: NSImage?
    let goalSprite: NSImage?
    let tailSprite: NSImage?
    let frontWingSprite: NSImage?
    let abdomenSprite: NSImage?
    let mountSprite: NSImage?
    let limbSprites: [NSImage?]
    let directory: URL
}

final class SkinManager {
    /// 内置皮肤根目录（Bundle.main/Resources/skins 或 ./skins，取首个存在者）
    private let builtinRoot: URL?
    /// 用户自定义皮肤根目录（~/Library/Application Support/ContextParade/skins）
    let userRoot: URL
    private(set) var installedSkins: [LoadedSkin] = []
    /// 来自用户目录（新增或同 ID 覆盖内置）的皮肤 ID
    private(set) var userSkinIds: Set<String> = []

    init(builtinRoots: [URL] = AppPaths.builtinSkinsRoots, userRoot: URL = AppPaths.userSkinsDir) {
        self.builtinRoot = builtinRoots.first
        self.userRoot = userRoot
        reloadInstalledSkins()
    }

    func reloadInstalledSkins() {
        var merged: [String: LoadedSkin] = [:]
        var fromUser: Set<String> = []
        if let root = builtinRoot {
            for skin in loadSkins(in: root) { merged[skin.config.id] = skin }
        }
        for skin in loadSkins(in: userRoot) {
            merged[skin.config.id] = skin   // 同 ID 覆盖内置
            fromUser.insert(skin.config.id)
        }
        installedSkins = merged.values.sorted { $0.config.id < $1.config.id }
        userSkinIds = fromUser
        fputs("SkinManager: builtin=\(builtinRoot?.lastPathComponent ?? "none") user=\(fromUser.sorted()) total=\(installedSkins.count)\n", stderr)
    }

    /// 仅接受 skin.json 能正常解码的目录，避免损坏的自定义皮肤回退成默认圣诞配置并误覆盖
    private func loadSkins(in root: URL) -> [LoadedSkin] {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        var list: [LoadedSkin] = []
        for dir in entries.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let jsonURL = dir.appendingPathComponent("skin.json")
            guard let data = try? Data(contentsOf: jsonURL) else { continue }
            guard (try? JSONDecoder().decode(SkinConfig.self, from: data)) != nil else {
                fputs("SkinManager: skip invalid skin.json at \(dir.lastPathComponent)\n", stderr)
                continue
            }
            list.append(SkinConfig.load(from: dir))
        }
        return list
    }

    func skin(withId id: String) -> LoadedSkin? {
        installedSkins.first { $0.config.id == id }
    }

    func isUserSkin(_ id: String) -> Bool { userSkinIds.contains(id) }

    /// 方案 B：7 个节日/盛景日期窗口自动切换，其余空白日期默认常驻 08_steam_train（复古彩虹小火车）
    func scheduledSkinId(for date: Date = Date()) -> String {
        let greg = Calendar(identifier: .gregorian)
        let month = greg.component(.month, from: date)
        let day = greg.component(.day, from: date)
        let mmdd = month * 100 + day

        // 1. 12/01 – 12/31: 圣诞老人驯鹿雪橇
        if mmdd >= 1201 && mmdd <= 1231 {
            return "01_christmas"
        }
        // 2. 01/01 – 02/28（或农历正月十七元宵节后两天内）: 财神骑锦鲤
        if (mmdd >= 101 && mmdd <= 228) || isInSpringFestivalLunarWindow(date) {
            return "02_spring_festival"
        }
        // 3. 03/15 – 04/30: 骑单车追樱花的小猫
        if mmdd >= 315 && mmdd <= 430 {
            return "03_spring_sakura"
        }
        // 4. 农历端午节前 5 天 – 后 2 天: 赛龙舟
        if isWithinLunarHoliday(date, lunarMonth: 5, lunarDay: 5, daysBefore: 5, daysAfter: 2) {
            return "04_dragon_boat"
        }
        // 5. 07/01 – 08/15: 蓝绿琉璃蜻蜓
        if mmdd >= 701 && mmdd <= 815 {
            return "05_summer_dragonfly"
        }
        // 6. 农历中秋前 7 天 – 10/07: 玉兔踏祥云奔月
        if isInMidAutumnWindow(date, mmdd: mmdd) {
            return "06_mid_autumn"
        }
        // 7. 10/25 – 11/15: 骑扫帚的小女巫
        if mmdd >= 1025 && mmdd <= 1115 {
            return "07_autumn_witch"
        }
        // 8. 其余所有空白日期默认常驻复古彩虹小火车
        return "08_steam_train"
    }

    func resolveActiveSkin(mode: String, date: Date = Date()) -> LoadedSkin {
        if mode != "auto", let explicit = skin(withId: mode) {
            return explicit
        }
        let targetId = scheduledSkinId(for: date)
        if let exact = skin(withId: targetId) {
            return exact
        }
        // 若目标窗口皮肤尚未制作完成，按规范回退：优先常驻小火车 -> 圣诞 -> 任意已安装
        if let train = skin(withId: "08_steam_train") {
            return train
        }
        if let xmas = skin(withId: "01_christmas") {
            return xmas
        }
        if let first = installedSkins.first {
            return first
        }
        let fallbackDir = (builtinRoot ?? userRoot).appendingPathComponent("01_christmas")
        return SkinConfig.load(from: fallbackDir)
    }

    func nextSkinId(after currentId: String) -> String {
        guard !installedSkins.isEmpty else { return currentId }
        if let idx = installedSkins.firstIndex(where: { $0.config.id == currentId }) {
            return installedSkins[(idx + 1) % installedSkins.count].config.id
        }
        return installedSkins[0].config.id
    }

    // MARK: - 农历节日窗口计算（Swift 原生 Calendar(.chinese)）

    private func lunarMonthDay(_ date: Date, chinese: Calendar) -> DateComponents {
        if #available(macOS 14.0, *) {
            return chinese.dateComponents([.month, .day, .isLeapMonth], from: date)
        } else {
            return chinese.dateComponents([.month, .day], from: date)
        }
    }

    private func isInSpringFestivalLunarWindow(_ date: Date) -> Bool {
        let chinese = Calendar(identifier: .chinese)
        let comps = lunarMonthDay(date, chinese: chinese)
        if comps.isLeapMonth == true { return false }
        return comps.month == 1 && (comps.day ?? 99) <= 17
    }

    private func isWithinLunarHoliday(_ date: Date, lunarMonth: Int, lunarDay: Int, daysBefore: Int, daysAfter: Int) -> Bool {
        let chinese = Calendar(identifier: .chinese)
        let greg = Calendar(identifier: .gregorian)
        let dayStart = greg.startOfDay(for: date)
        for offset in (-daysAfter)...daysBefore {
            guard let probe = greg.date(byAdding: .day, value: offset, to: dayStart) else { continue }
            let comps = lunarMonthDay(probe, chinese: chinese)
            if comps.isLeapMonth != true && comps.month == lunarMonth && comps.day == lunarDay {
                return true
            }
        }
        return false
    }

    private func isInMidAutumnWindow(_ date: Date, mmdd: Int) -> Bool {
        if mmdd >= 1001 && mmdd <= 1007 { return true }
        let greg = Calendar(identifier: .gregorian)
        let chinese = Calendar(identifier: .chinese)
        let dayStart = greg.startOfDay(for: date)
        // 检查未来 0..7 天内是否命中农历八月十五（中秋前 7 天起）
        for offset in 0...7 {
            guard let probe = greg.date(byAdding: .day, value: offset, to: dayStart) else { continue }
            let comps = lunarMonthDay(probe, chinese: chinese)
            if comps.isLeapMonth != true && comps.month == 8 && comps.day == 15 {
                return true
            }
        }
        // 检查已过中秋且仍在 10/07 之前（农历 8 月 15 之后到公历 10/07）
        if mmdd < 1007 {
            for offset in 1...30 {
                guard let probe = greg.date(byAdding: .day, value: -offset, to: dayStart) else { continue }
                let comps = lunarMonthDay(probe, chinese: chinese)
                if comps.isLeapMonth != true && comps.month == 8 && comps.day == 15 {
                    return true
                }
            }
        }
        return false
    }
}
