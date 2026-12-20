import AppKit
import Foundation

/// ContextParade Step 1：自定义皮肤目录 / 皮肤重载 / 数据源切换 / 定位模式切换
extension AppDelegate {

    // MARK: - 菜单构建

    func addParadeMenuItems(to menu: NSMenu) {
        let openDir = NSMenuItem(title: L10n.openUserSkinsDir, action: #selector(openUserSkinsFolder), keyEquivalent: "")
        openDir.target = self
        menu.addItem(openDir)

        let reload = NSMenuItem(title: L10n.reloadSkins, action: #selector(reloadSkins), keyEquivalent: "")
        reload.target = self
        menu.addItem(reload)
        menu.addItem(.separator())

        let sourceMenu = NSMenu()
        menuSourceItems.removeAll()
        for (kind, title) in [(DataSourceKind.antigravity, watcher.displayName),
                              (DataSourceKind.jsonFile, L10n.sourceJSONMenu)] {
            let it = NSMenuItem(title: title, action: #selector(selectDataSource(_:)), keyEquivalent: "")
            it.representedObject = kind.rawValue
            it.target = self
            sourceMenu.addItem(it)
            menuSourceItems[kind] = it
        }
        let sourceParent = NSMenuItem(title: L10n.dataSourceMenu, action: nil, keyEquivalent: "")
        sourceParent.submenu = sourceMenu
        menu.addItem(sourceParent)

        let posMenu = NSMenu()
        menuPositionItems.removeAll()
        for (mode, title) in [(PositionMode.attach, L10n.positionAttach),
                              (PositionMode.floating, L10n.positionFloating)] {
            let it = NSMenuItem(title: title, action: #selector(selectPositionMode(_:)), keyEquivalent: "")
            it.representedObject = mode.rawValue
            it.target = self
            posMenu.addItem(it)
            menuPositionItems[mode] = it
        }
        let posParent = NSMenuItem(title: L10n.positionModeMenu, action: nil, keyEquivalent: "")
        posParent.submenu = posMenu
        menu.addItem(posParent)

        let langMenu = NSMenu()
        menuLanguageItems.removeAll()
        for (lang, title) in [(AppLanguage.system, L10n.languageSystem),
                              (AppLanguage.zh, L10n.languageZh),
                              (AppLanguage.en, L10n.languageEn)] {
            let it = NSMenuItem(title: title, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            it.representedObject = lang.rawValue
            it.target = self
            langMenu.addItem(it)
            menuLanguageItems[lang] = it
        }
        let langParent = NSMenuItem(title: L10n.languageMenu, action: nil, keyEquivalent: "")
        langParent.submenu = langMenu
        menu.addItem(langParent)
    }

    func rebuildSkinSubmenu() {
        skinSubmenu.removeAllItems()
        menuAutoSkinItem = NSMenuItem(title: L10n.autoSkinPlanB, action: #selector(selectAutoSkin), keyEquivalent: "")
        menuAutoSkinItem.target = self
        skinSubmenu.addItem(menuAutoSkinItem)
        skinSubmenu.addItem(.separator())
        menuSkinItems.removeAll()
        for loaded in skinManager.installedSkins {
            let tag = skinManager.isUserSkin(loaded.config.id) ? L10n.customSkinTag : ""
            let item = NSMenuItem(
                title: "\(loaded.config.resolvedMenuIcon) \(loaded.config.localizedName)\(tag)",
                action: #selector(selectManualSkin(_:)),
                keyEquivalent: ""
            )
            item.representedObject = loaded.config.id
            item.target = self
            skinSubmenu.addItem(item)
            menuSkinItems[loaded.config.id] = item
        }
    }

    func refreshParadeMenuStates() {
        for (kind, item) in menuSourceItems {
            item.state = (kind == dataSource.kind) ? .on : .off
        }
        for (mode, item) in menuPositionItems {
            item.state = (mode == prefs.positionMode) ? .on : .off
        }
        for (lang, item) in menuLanguageItems {
            item.state = (lang == L10n.preference) ? .on : .off
        }
    }

    // MARK: - 语言切换

    @objc func selectLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let lang = AppLanguage(rawValue: raw) else { return }
        prefs.language = lang
        L10n.preference = lang
        fputs("Language switched to: \(lang.rawValue) (isChinese=\(L10n.isChinese))\n", stderr)
        rebuildMainMenu()
        hudView.needsDisplay = true
    }

    // MARK: - 皮肤目录与重载

    @objc func openUserSkinsFolder() {
        let dir = skinManager.userRoot
        AppPaths.ensureDirectory(dir)
        NSWorkspace.shared.open(dir)
    }

    @objc func reloadSkins() {
        skinManager.reloadInstalledSkins()
        rebuildSkinSubmenu()
        // 若手动选中的皮肤已被删除，resolveActiveSkin 会按方案 B 自动回退
        applyActiveSkin(skinManager.resolveActiveSkin(mode: prefs.skinSelectionMode))
    }

    // MARK: - 数据源切换

    @objc func selectDataSource(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let kind = DataSourceKind(rawValue: raw) else { return }
        switchDataSource(to: kind)
    }

    func switchDataSource(to kind: DataSourceKind) {
        prefs.dataSource = kind
        if kind == .jsonFile { jsonSource.ensureSampleFileExists() }
        dataSource = (kind == .jsonFile) ? jsonSource : watcher
        status = ContextStatus()
        hudView.celebrationTime = 0
        fputs("Data source switched to: \(kind.rawValue) (\(dataSource.displayName))\n", stderr)
        pollContextAsync(syncProgressNow: true)
        refreshMenuStates()
    }

    // MARK: - 定位模式

    @objc func selectPositionMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let mode = PositionMode(rawValue: raw),
              mode != prefs.positionMode else { return }
        prefs.positionMode = mode
        fputs("Position mode switched to: \(mode.rawValue)\n", stderr)
        hidePanelImmediately(clearWindowCache: true, resetStablePID: true)
        syncWindowFrame(fadeIn: true, forceFullScan: true, bypassSettle: true)
        updateActiveMonitoringState()
        refreshMenuStates()
    }

    /// 桌面底部自由悬浮：以主屏（菜单栏所在屏）可见区域底部居中为基准，叠加独立偏移（不随鼠标跨屏跳动）
    func floatingPanelRect() -> NSRect {
        let screen = NSScreen.screens.first ?? NSScreen.main
        let vf = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let w = min(prefs.barWidth, max(360, vf.width - 40))
        let x = vf.midX - w / 2.0 + prefs.floatOffsetX
        let y = vf.minY + prefs.floatOffsetBottom
        return NSRect(x: round(x * 2.0) / 2.0, y: round(y * 2.0) / 2.0, width: round(w), height: hudHeight)
    }

    /// 拖动 / 上下微调：按当前定位模式写入各自独立偏移
    func nudgePosition(dx: CGFloat, dy: CGFloat) {
        if prefs.positionMode == .floating {
            prefs.floatOffsetX += dx
            prefs.floatOffsetBottom += dy
        } else {
            prefs.offsetX += dx
            prefs.offsetFromBottom += dy
        }
        syncWindowFrame()
    }
}
