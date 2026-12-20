import Foundation

enum AppLanguage: String, CaseIterable {
    case system = "system"
    case zh = "zh"
    case en = "en"
}

enum L10n {
    static var preference: AppLanguage = .system

    static var isChinese: Bool {
        switch preference {
        case .zh:
            return true
        case .en:
            return false
        case .system:
            let primary = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return primary.hasPrefix("zh")
        }
    }

    static func t(_ zh: String, _ en: String) -> String {
        isChinese ? zh : en
    }

    // MARK: - Status & HUD

    static var contextLoading: String { t("上下文：读取中…", "Context: Loading…") }
    static var currentSession: String { t("当前会话", "Current Chat") }
    static var newChat: String { t("新对话", "New Chat") }
    static var jsonProgress: String { t("JSON 进度", "JSON Progress") }
    static var statePausedTag: String { t(" · 已暂停", " · Paused") }
    static var demoPrefix: String { t("演示", "Demo") }

    static func sessionLabel(_ title: String) -> String {
        t("会话「\(title)」", "Chat \"\(title)\"")
    }

    static func jsonStatusLine(name: String, pct: Int, pausedTag: String) -> String {
        t("\(name)：\(pct)%\(pausedTag)", "\(name): \(pct)%\(pausedTag)")
    }

    static func contextStatusLine(label: String, pct: Int, steps: Int, tokK: Int, pausedTag: String) -> String {
        t("\(label)：\(pct)% · \(steps)步 · \(tokK)k tok\(pausedTag)",
          "\(label): \(pct)% · \(steps) steps · \(tokK)k tok\(pausedTag)")
    }

    static func waitingJSON(_ fileName: String) -> String {
        t("等待 \(fileName)", "Waiting for \(fileName)")
    }

    static func dragHint(icon: String) -> String {
        t("拖动对齐白线 · 完成后点顶部\(icon)锁定",
          "Drag to align · Click \(icon) in menu bar to lock")
    }

    // MARK: - Main Menu

    static func toggleAnimTitle(isPaused: Bool) -> String {
        isPaused
            ? t("载入恢复动画（⌃⌥H）", "Resume Animation (⌃⌥H)")
            : t("收起暂停动画（⌃⌥H）", "Hide & Pause Animation (⌃⌥H)")
    }

    static var modeLive: String { t("实时上下文进度模式", "Live Context Progress Mode") }
    static var modeDemoLoop: String { t("循环演示 0→100% 动画（单次 ⌃⌥P）", "Loop Demo 0→100% (Once: ⌃⌥P)") }
    static var modeShowcase3: String { t("三态定点演示（绿 35% → 黄 78% → 红 100%）", "3-State Showcase (35% → 78% → 100%)") }

    static var switchSkin: String { t("切换皮肤（⌃⌥S）", "Switch Skin (⌃⌥S)") }
    static var autoSkinPlanB: String { t("自动按日期切换（方案 B）", "Auto by Season (Schedule B)") }
    static var customSkinTag: String { t("（自定义）", " (Custom)") }
    static var openUserSkinsDir: String { t("打开自定义皮肤目录", "Open Custom Skins Folder") }
    static var reloadSkins: String { t("重载皮肤", "Reload Skins") }

    static var dataSourceMenu: String { t("进度数据源", "Progress Data Source") }
    static var sourceAntigravity: String { t("Antigravity 会话上下文", "Antigravity Session Context") }
    static var sourceJSONMenu: String {
        t("通用 JSON 文件（~/.config/contextparade/progress.json）",
          "Generic JSON File (~/.config/contextparade/progress.json)")
    }
    static func sourceJSONShort(_ fileName: String) -> String {
        t("JSON 文件（\(fileName)）", "JSON File (\(fileName))")
    }

    static var positionModeMenu: String { t("窗口定位模式", "Window Position Mode") }
    static var positionAttach: String { t("贴附 Antigravity 窗口", "Attach to Antigravity Window") }
    static var positionFloating: String { t("桌面底部自由悬浮", "Float at Bottom of Screen") }

    static var languageMenu: String { t("语言 / Language", "Language / 语言") }
    static var languageSystem: String { t("跟随系统", "System Default") }
    static var languageZh: String { "简体中文" }
    static var languageEn: String { "English" }

    static func dragLockTitle(isUnlocked: Bool) -> String {
        isUnlocked
            ? t("锁定位置（恢复鼠标穿透）", "Lock Position (Restore Click-Through)")
            : t("解锁拖动对齐白线", "Unlock Drag to Align")
    }

    static var nudgeUp: String { t("上移 8px", "Move Up 8px") }
    static var nudgeDown: String { t("下移 8px", "Move Down 8px") }
    static var barWidthMenu: String { t("调整跑道宽度", "Track Width") }
    static func barWidthItem(_ w: Int) -> String { t("宽度 \(w)px", "Width \(w)px") }
    static var resetPosition: String { t("恢复默认位置", "Reset Default Position") }

    static var followActive: String { t("仅在 Antigravity 激活时显示", "Show Only When Antigravity Is Active") }
    static var hideOnDrag: String { t("拖动窗口时自动隐身（零晃动）", "Hide While Dragging Window (Zero Jitter)") }
    static var hoverFade: String { t("鼠标靠近自动避让（防遮挡弹窗）", "Auto-Fade on Mouse Hover") }
    static var quitWithApp: String { t("随 Antigravity 退出自动退出", "Quit When Antigravity Quits") }
    static var autoStart: String { t("开机自动启动（打开 Antigravity 自动出现）", "Launch at Login (Auto-Appear with Antigravity)") }

    static func quitApp(_ name: String) -> String {
        t("退出 \(name)", "Quit \(name)")
    }
}
