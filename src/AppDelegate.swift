import AppKit
import Carbon
import Foundation
import QuartzCore

final class HudPanel: NSPanel {
    var onDragDelta: ((CGFloat, CGFloat) -> Void)?
    private var dragStartScreen: NSPoint?

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    override func mouseDown(with event: NSEvent) {
        dragStartScreen = NSEvent.mouseLocation
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = dragStartScreen else { return }
        let cur = NSEvent.mouseLocation
        let dx = cur.x - start.x
        let dy = cur.y - start.y
        dragStartScreen = cur
        onDragDelta?(dx, dy)
    }

    override func mouseUp(with event: NSEvent) {
        dragStartScreen = nil
    }
}

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    let prefs = HudPrefs()
    let watcher = ContextWatcher()
    let jsonSource = JSONFileProgressSource()
    var dataSource: ProgressDataSource!
    private let hotKeys = GlobalHotKeyManager()
    private let launchAgent = LaunchAgentManager()
    private var instanceLockFD: Int32 = -1
    var skinManager: SkinManager!
    var activeSkinId: String = "01_christmas"

    var panel: HudPanel!
    var hudView: HudView!
    var statusItem: NSStatusItem!
    var skinSubmenu: NSMenu!
    var menuSourceItems: [DataSourceKind: NSMenuItem] = [:]
    var menuPositionItems: [PositionMode: NSMenuItem] = [:]
    var menuLanguageItems: [AppLanguage: NSMenuItem] = [:]

    private var animTimer: Timer?
    private var pollTimer: Timer?
    private var burstTrackTimer: Timer?
    private var displayLink: AnyObject?
    private let pollQueue = DispatchQueue(label: "com.hud.contextpoll", qos: .utility)
    private var isPollingContext = false

    private var mouseDragMonitor: Any?
    private var clickPollWorkItem: DispatchWorkItem?
    private var appearSettleWorkItem: DispatchWorkItem?
    private var lastFrameMoveTime: CFAbsoluteTime = 0
    private var lastKnownWindowFrame: NSRect = .zero
    private var isHiddenForWindowMove = false
    private var isHiddenForHover = false
    private var hoverInsideSince: CFAbsoluteTime = 0
    private var hoverOutsideSince: CFAbsoluteTime = 0
    private var lastStableOwnerPID: pid_t = 0
    private var lastStableWindowID: CGWindowID = 0
    private var pendingAppearWindowID: CGWindowID = 0
    private var pendingAppearFrame: NSRect = .zero
    private var pendingAppearSince: CFAbsoluteTime = 0

    var status = ContextStatus()
    var isVisible = false
    var isUserPaused = false
    var isDragUnlocked = false
    private var isDemoMode = true   // 启动先跑一次 0→100% 演示，方便立刻看圣诞老人完整效果
    private var demoLooping = false
    private var demoElapsed: CGFloat = 0.0
    private var isShowcase3 = false
    private var showcaseElapsed: CGFloat = 0.0
    let hudHeight: CGFloat = 82.0

    private var menuToggleItem: NSMenuItem!
    private var menuLiveItem: NSMenuItem!
    private var menuDemoItem: NSMenuItem!
    private var menuShowcaseItem: NSMenuItem!
    private var menuDragItem: NSMenuItem!
    var menuInfoItem: NSMenuItem!
    private var menuFollowItem: NSMenuItem!
    private var menuHideOnDragItem: NSMenuItem!
    private var menuHoverFadeItem: NSMenuItem!
    private var menuQuitWithAppItem: NSMenuItem!
    private var menuAutoStartItem: NSMenuItem!
    var menuAutoSkinItem: NSMenuItem!
    var menuSkinItems: [String: NSMenuItem] = [:]

    static func main() {
        if let idx = CommandLine.arguments.firstIndex(of: "--export-demos"),
           idx + 1 < CommandLine.arguments.count {
            DemoExporter.run(outputDir: CommandLine.arguments[idx + 1])
            exit(0)
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !acquireSingleInstanceLock() {
            fputs("\(AppPaths.appName) is already running; exiting duplicate instance.\n", stderr)
            NSApp.terminate(nil)
            return
        }
        L10n.preference = prefs.language
        if let idx = CommandLine.arguments.firstIndex(of: "--lang"), idx + 1 < CommandLine.arguments.count,
           let cliLang = AppLanguage(rawValue: CommandLine.arguments[idx + 1].lowercased()) {
            L10n.preference = cliLang
        }
        dataSource = (prefs.dataSource == .jsonFile) ? jsonSource : watcher
        if CommandLine.arguments.contains("--live") {
            isDemoMode = false
        }
        if CommandLine.arguments.contains("--showcase3") {
            isDemoMode = false
            isShowcase3 = true
            showcaseElapsed = 0.0
        }
        skinManager = SkinManager()
        if let idx = CommandLine.arguments.firstIndex(of: "--skin"), idx + 1 < CommandLine.arguments.count {
            let cliSkin = CommandLine.arguments[idx + 1]
            if cliSkin == "auto" || skinManager.skin(withId: cliSkin) != nil {
                prefs.skinSelectionMode = cliSkin
            }
        }
        let initialSkin = skinManager.resolveActiveSkin(mode: prefs.skinSelectionMode)
        activeSkinId = initialSkin.config.id
        let skin = initialSkin.config
        let sprite = initialSkin.sprite
        let goalSprite = initialSkin.goalSprite
        let tailSprite = initialSkin.tailSprite
        let frontWingSprite = initialSkin.frontWingSprite
        let abdomenSprite = initialSkin.abdomenSprite
        let mountSprite = initialSkin.mountSprite
        let limbSprites = initialSkin.limbSprites

        let initRect = NSRect(x: 320, y: 200, width: prefs.barWidth, height: hudHeight)
        panel = HudPanel(
            contentRect: initRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.animationBehavior = .none
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.ignoresMouseEvents = true

        hudView = HudView(
            frame: NSRect(origin: .zero, size: initRect.size),
            skin: skin,
            sprite: sprite,
            goalSprite: goalSprite,
            tailSprite: tailSprite,
            frontWingSprite: frontWingSprite,
            abdomenSprite: abdomenSprite,
            mountSprite: mountSprite,
            limbSprites: limbSprites,
            skinDirectory: initialSkin.directory
        )
        panel.contentView = hudView
        panel.onDragDelta = { [weak self] dx, dy in
            guard let self = self, self.isDragUnlocked else { return }
            self.nudgePosition(dx: dx, dy: dy)
        }

        setupMenuBar()
        setupGlobalHotKeys()
        setupWindowEventObservers()
        launchAgent.migrateLegacyIfNeeded()
        if launchAgent.isEnabled && prefs.quitWithAntigravity {
            prefs.quitWithAntigravity = false
        }
        if dataSource.kind != .antigravity || watcher.antigravityAppState().isRunning {
            status = dataSource.poll()
            if !isDemoMode && !isShowcase3 {
                hudView.displayProgress = status.progress
                hudView.level = status.level
                hudView.isDemoMode = false
            }
        }
        refreshMenuStates()
        syncWindowFrame(forceFullScan: true, bypassSettle: true)
        updateActiveMonitoringState()
        // 兼容一键联动冷启动时 Antigravity 窗口尚未就绪的短暂窗口期
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self, !self.isUserPaused, !self.isVisible else { return }
            self.syncWindowFrame(forceFullScan: true)
            self.updateActiveMonitoringState()
        }
    }

    private func acquireSingleInstanceLock() -> Bool {
        let lockPath = (NSTemporaryDirectory() as NSString).appendingPathComponent("com.contextparade.instance.lock")
        let fd = open(lockPath, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return true }
        if flock(fd, LOCK_EX | LOCK_NB) != 0 {
            close(fd)
            return false
        }
        instanceLockFD = fd
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopTimers()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
        hotKeys.unregisterAll()
        if instanceLockFD >= 0 {
            flock(instanceLockFD, LOCK_UN)
            close(instanceLockFD)
            instanceLockFD = -1
        }
    }

    private func setupWindowEventObservers() {
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(handleWorkspaceAppSwitch(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        ws.addObserver(self, selector: #selector(handleWorkspaceAppDeactivate(_:)), name: NSWorkspace.didDeactivateApplicationNotification, object: nil)
        ws.addObserver(self, selector: #selector(handleWorkspaceSpaceChange), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        ws.addObserver(self, selector: #selector(handleWorkspaceAppUnhideOrLaunch(_:)), name: NSWorkspace.didUnhideApplicationNotification, object: nil)
        ws.addObserver(self, selector: #selector(handleWorkspaceAppUnhideOrLaunch(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        ws.addObserver(self, selector: #selector(handleWorkspaceAppHide(_:)), name: NSWorkspace.didHideApplicationNotification, object: nil)
        ws.addObserver(self, selector: #selector(handleWorkspaceAppTerminate(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleScreenParamsChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    private func isAntigravityNotification(_ note: Notification, requireRegularPolicy: Bool = true) -> Bool {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return false }
        if requireRegularPolicy && app.activationPolicy != .regular { return false }
        let name = app.localizedName ?? ""
        if !requireRegularPolicy && name.localizedCaseInsensitiveContains("Helper") { return false }
        return name.localizedCaseInsensitiveContains("Antigravity")
    }

    @objc private func handleWorkspaceAppSwitch(_ note: Notification) {
        guard !isUserPaused else { return }
        if prefs.positionMode == .attach && prefs.followOnlyWhenActive && !isDragUnlocked && !isAntigravityNotification(note) {
            hidePanelImmediately(clearWindowCache: false)
            updateActiveMonitoringState()
            return
        }
        if isAntigravityNotification(note) {
            pollContextAsync()
        }
        syncWindowFrame(forceFullScan: true)
        updateActiveMonitoringState()
    }

    @objc private func handleWorkspaceAppDeactivate(_ note: Notification) {
        guard !isUserPaused else { return }
        if prefs.positionMode == .attach && prefs.followOnlyWhenActive && !isDragUnlocked && isAntigravityNotification(note) {
            hidePanelImmediately(clearWindowCache: false)
            updateActiveMonitoringState()
        }
    }

    @objc private func handleWorkspaceAppHide(_ note: Notification) {
        if prefs.positionMode == .attach && isAntigravityNotification(note) {
            hidePanelImmediately(clearWindowCache: true)
            updateActiveMonitoringState()
        }
    }

    @objc private func handleWorkspaceAppTerminate(_ note: Notification) {
        if isAntigravityNotification(note, requireRegularPolicy: false) {
            guard !watcher.antigravityAppState().isRunning else { return }
            if prefs.positionMode == .attach {
                hidePanelImmediately(clearWindowCache: true, resetStablePID: true)
            }
            updateActiveMonitoringState()
            if prefs.quitWithAntigravity {
                fputs("Antigravity terminated; quitting \(AppPaths.appName) automatically.\n", stderr)
                NSApp.terminate(nil)
            }
        }
    }

    @objc private func handleWorkspaceAppUnhideOrLaunch(_ note: Notification) {
        guard !isUserPaused else { return }
        if isAntigravityNotification(note) {
            watcher.invalidateWindowCache()
            pollContextAsync(syncProgressNow: true)
            syncWindowFrame(forceFullScan: true)
            updateActiveMonitoringState()
        }
    }

    @objc private func handleWorkspaceSpaceChange() {
        guard !isUserPaused else { return }
        hidePanelImmediately(clearWindowCache: true)
        syncWindowFrame(forceFullScan: true)
        updateActiveMonitoringState()
    }

    @objc private func handleScreenParamsChanged() {
        watcher.refreshScreenMetrics()
        guard !isUserPaused else { return }
        syncWindowFrame(forceFullScan: true)
        updateActiveMonitoringState()
    }

    private func ensureAnimTimerRunning() {
        guard animTimer == nil && !isUserPaused else { return }
        // 30fps lightweight animation + fast single-window position check (~0.1ms)
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tickAnimation(dt: 1.0 / 30.0)
        }
        RunLoop.main.add(t, forMode: .common)
        animTimer = t
    }

    private func stopAnimTimer() {
        animTimer?.invalidate()
        animTimer = nil
    }

    private func shouldRunActivePoll() -> Bool {
        guard !isUserPaused else { return false }
        // 桌面自由悬浮模式不依赖 Antigravity 窗口：只要未暂停即持续轮询当前数据源
        if prefs.positionMode == .floating { return true }
        let ag = watcher.antigravityAppState()
        guard ag.isRunning && ag.isVisible else { return false }
        return !prefs.followOnlyWhenActive || ag.isFrontmost || isDragUnlocked
    }

    private func ensurePollTimerRunning() {
        guard pollTimer == nil && !isUserPaused else { return }
        // 0.8s context log polling (0 token cost; 仅在 Antigravity 运行且需要显示时启用)
        let t = Timer(timeInterval: 0.8, repeats: true) { [weak self] _ in
            self?.tickPoll()
        }
        RunLoop.main.add(t, forMode: .common)
        pollTimer = t
    }

    private func stopPollTimer() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    func updateActiveMonitoringState() {
        if shouldRunActivePoll() {
            ensurePollTimerRunning()
        } else {
            stopPollTimer()
        }
        if isVisible && !isUserPaused {
            startMouseDragMonitor()
        } else {
            stopMouseDragMonitor()
        }
    }

    private func startTimers() {
        if isVisible {
            ensureAnimTimerRunning()
        }
        updateActiveMonitoringState()
    }

    private func stopTimers() {
        stopAnimTimer()
        stopPollTimer()
        appearSettleWorkItem?.cancel()
        appearSettleWorkItem = nil
        stopBurstTracking()
        stopMouseDragMonitor()
    }

    private func startMouseDragMonitor() {
        guard mouseDragMonitor == nil else { return }
        // 全局鼠标事件：唤醒 120Hz DisplayLink 单一时钟源，并在左键松开后轻量触发一次会话切换检测
        mouseDragMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            guard let self = self, !self.isUserPaused else { return }
            self.engageBurstTracking()
            if event.type == .leftMouseUp {
                self.scheduleClickContextPoll()
            }
        }
    }

    private func scheduleClickContextPoll() {
        clickPollWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self = self, !self.isUserPaused else { return }
            self.pollContextAsync()
        }
        clickPollWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    private func stopMouseDragMonitor() {
        clickPollWorkItem?.cancel()
        clickPollWorkItem = nil
        if let monitor = mouseDragMonitor {
            NSEvent.removeMonitor(monitor)
            mouseDragMonitor = nil
        }
    }

    private var isHighFreqTrackingActive: Bool {
        if #available(macOS 14.0, *), let dl = displayLink as? CADisplayLink {
            return !dl.isPaused
        }
        return burstTrackTimer != nil
    }

    private func engageBurstTracking() {
        lastFrameMoveTime = CFAbsoluteTimeGetCurrent()
        guard !isUserPaused else { return }
        if #available(macOS 14.0, *) {
            if displayLink == nil {
                let dl = panel.displayLink(target: self, selector: #selector(onDisplayLinkTick(_:)))
                dl.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
                dl.add(to: .main, forMode: .common)
                displayLink = dl
            }
            if let dl = displayLink as? CADisplayLink, dl.isPaused {
                dl.isPaused = false
            }
            return
        }
        guard burstTrackTimer == nil else { return }
        let t = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.handleHighFreqTick()
        }
        RunLoop.main.add(t, forMode: .common)
        burstTrackTimer = t
    }

    @available(macOS 14.0, *)
    @objc private func onDisplayLinkTick(_ link: CADisplayLink) {
        handleHighFreqTick()
    }

    private func handleHighFreqTick() {
        let now = CFAbsoluteTimeGetCurrent()
        let leftPressed = (NSEvent.pressedMouseButtons & 1) != 0
        syncWindowFrame(forceFullScan: false)

        if isHiddenForWindowMove {
            let settleDelay = leftPressed ? 0.16 : 0.06
            if now - lastFrameMoveTime >= settleDelay {
                revealAfterWindowMove()
            }
        }

        if isUserPaused || (!leftPressed && !isHiddenForWindowMove && now - lastFrameMoveTime > 0.30) {
            pauseBurstTracking()
        }
    }

    private func revealAfterWindowMove() {
        guard isHiddenForWindowMove else { return }
        isHiddenForWindowMove = false
        guard isVisible && !isUserPaused else { return }
        guard let win = watcher.findAntigravityWindow(forceFullScan: false),
              (!prefs.followOnlyWhenActive || win.isFrontmost || isDragUnlocked) else {
            hidePanelImmediately(clearWindowCache: true)
            return
        }
        if prefs.fadeOnMouseHover && !isDragUnlocked && isMouseInHoverZone() {
            isHiddenForHover = true
            hoverInsideSince = CFAbsoluteTimeGetCurrent()
            hoverOutsideSince = 0
            panel.alphaValue = 0.0
            return
        }
        isHiddenForHover = false
        hoverInsideSince = 0
        hoverOutsideSince = 0
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.10
            panel.animator().alphaValue = 1.0
        }
    }

    private func isMouseInHoverZone() -> Bool {
        let f = panel.frame
        let padX: CGFloat = 28.0
        let padBottom: CGFloat = 6.0
        let padTop: CGFloat = 18.0
        let hotRect = NSRect(
            x: f.minX - padX,
            y: f.minY - padBottom,
            width: f.width + padX * 2.0,
            height: f.height + padBottom + padTop
        )
        return hotRect.contains(NSEvent.mouseLocation)
    }

    private func setPanelHoverAlpha(_ targetAlpha: CGFloat, duration: TimeInterval) {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = duration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().alphaValue = targetAlpha
        }
    }

    private func updateHoverAvoidance() {
        guard isVisible && !isUserPaused && !isHiddenForWindowMove else { return }
        guard prefs.fadeOnMouseHover && !isDragUnlocked else {
            hoverInsideSince = 0
            hoverOutsideSince = 0
            if isHiddenForHover {
                isHiddenForHover = false
                setPanelHoverAlpha(1.0, duration: 0.16)
            }
            return
        }

        let now = CFAbsoluteTimeGetCurrent()
        if isMouseInHoverZone() {
            hoverOutsideSince = 0
            if !isHiddenForHover {
                if hoverInsideSince == 0 {
                    hoverInsideSince = now
                } else if now - hoverInsideSince >= 0.06 {
                    isHiddenForHover = true
                    setPanelHoverAlpha(0.0, duration: 0.14)
                }
            }
        } else {
            hoverInsideSince = 0
            if isHiddenForHover {
                if hoverOutsideSince == 0 {
                    hoverOutsideSince = now
                } else if now - hoverOutsideSince >= 0.25 {
                    isHiddenForHover = false
                    hoverOutsideSince = 0
                    setPanelHoverAlpha(1.0, duration: 0.22)
                }
            }
        }
    }

    private func pauseBurstTracking() {
        if #available(macOS 14.0, *), let dl = displayLink as? CADisplayLink {
            dl.isPaused = true
        }
        burstTrackTimer?.invalidate()
        burstTrackTimer = nil
    }

    private func stopBurstTracking() {
        if #available(macOS 14.0, *), let dl = displayLink as? CADisplayLink {
            dl.invalidate()
            displayLink = nil
        }
        burstTrackTimer?.invalidate()
        burstTrackTimer = nil
        isHiddenForWindowMove = false
    }

    private func setupGlobalHotKeys() {
        let mods = UInt32(controlKey | optionKey)
        // Control + Option + H: 收起暂停动画 / 载入恢复动画
        let okH = hotKeys.register(id: 1, keyCode: UInt32(kVK_ANSI_H), modifiers: mods) { [weak self] in
            self?.toggleAnimationVisibility()
        }
        // Control + Option + P: 播放一次 0→100% 完整演示动画（避开 ⌃⌥D 窗口分屏冲突）
        let okP = hotKeys.register(id: 2, keyCode: UInt32(kVK_ANSI_P), modifiers: mods) { [weak self] in
            self?.triggerSingleDemo()
        }
        // Control + Option + S: 一键轮切已上线皮肤
        let okS = hotKeys.register(id: 3, keyCode: UInt32(kVK_ANSI_S), modifiers: mods) { [weak self] in
            self?.cycleSkin()
        }
        fputs("HotKeys registered: Ctrl+Opt+H=\(okH), Ctrl+Opt+P=\(okP), Ctrl+Opt+S=\(okS)\n", stderr)
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = hudView.skin.resolvedMenuIcon
        rebuildMainMenu()
    }

    func rebuildMainMenu() {
        let menu = NSMenu()
        menuInfoItem = NSMenuItem(title: L10n.contextLoading, action: nil, keyEquivalent: "")
        menuInfoItem.isEnabled = false
        menu.addItem(menuInfoItem)

        menuToggleItem = NSMenuItem(title: L10n.toggleAnimTitle(isPaused: isUserPaused), action: #selector(toggleAnimationVisibility), keyEquivalent: "")
        menuToggleItem.target = self
        menu.addItem(menuToggleItem)
        menu.addItem(.separator())

        menuLiveItem = NSMenuItem(title: L10n.modeLive, action: #selector(switchToLive), keyEquivalent: "")
        menuLiveItem.target = self
        menu.addItem(menuLiveItem)

        menuDemoItem = NSMenuItem(title: L10n.modeDemoLoop, action: #selector(toggleDemoLoop), keyEquivalent: "")
        menuDemoItem.target = self
        menu.addItem(menuDemoItem)

        menuShowcaseItem = NSMenuItem(title: L10n.modeShowcase3, action: #selector(startShowcase3), keyEquivalent: "")
        menuShowcaseItem.target = self
        menu.addItem(menuShowcaseItem)

        skinSubmenu = NSMenu()
        rebuildSkinSubmenu()
        let skinParent = NSMenuItem(title: L10n.switchSkin, action: nil, keyEquivalent: "")
        skinParent.submenu = skinSubmenu
        menu.addItem(skinParent)
        addParadeMenuItems(to: menu)
        menu.addItem(.separator())

        menuDragItem = NSMenuItem(title: L10n.dragLockTitle(isUnlocked: isDragUnlocked), action: #selector(toggleDragLock), keyEquivalent: "")
        menuDragItem.target = self
        menu.addItem(menuDragItem)

        let nudgeUp = NSMenuItem(title: L10n.nudgeUp, action: #selector(moveUp), keyEquivalent: "")
        nudgeUp.target = self
        menu.addItem(nudgeUp)

        let nudgeDown = NSMenuItem(title: L10n.nudgeDown, action: #selector(moveDown), keyEquivalent: "")
        nudgeDown.target = self
        menu.addItem(nudgeDown)

        let widthMenu = NSMenu()
        for w in [520, 620, 720, 820] {
            let it = NSMenuItem(title: L10n.barWidthItem(w), action: #selector(setBarWidth(_:)), keyEquivalent: "")
            it.tag = w
            it.target = self
            widthMenu.addItem(it)
        }
        let widthParent = NSMenuItem(title: L10n.barWidthMenu, action: nil, keyEquivalent: "")
        widthParent.submenu = widthMenu
        menu.addItem(widthParent)

        let resetItem = NSMenuItem(title: L10n.resetPosition, action: #selector(resetPos), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())
        menuFollowItem = NSMenuItem(title: L10n.followActive, action: #selector(toggleFollowActive), keyEquivalent: "")
        menuFollowItem.target = self
        menu.addItem(menuFollowItem)

        menuHideOnDragItem = NSMenuItem(title: L10n.hideOnDrag, action: #selector(toggleHideOnDrag), keyEquivalent: "")
        menuHideOnDragItem.target = self
        menu.addItem(menuHideOnDragItem)

        menuHoverFadeItem = NSMenuItem(title: L10n.hoverFade, action: #selector(toggleHoverFade), keyEquivalent: "")
        menuHoverFadeItem.target = self
        menu.addItem(menuHoverFadeItem)

        menuQuitWithAppItem = NSMenuItem(title: L10n.quitWithApp, action: #selector(toggleQuitWithAntigravity), keyEquivalent: "")
        menuQuitWithAppItem.target = self
        menu.addItem(menuQuitWithAppItem)

        menuAutoStartItem = NSMenuItem(title: L10n.autoStart, action: #selector(toggleAutoStart), keyEquivalent: "")
        menuAutoStartItem.target = self
        menu.addItem(menuAutoStartItem)

        let quitItem = NSMenuItem(title: L10n.quitApp(AppPaths.appName), action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        refreshMenuStates()
    }

    func refreshMenuStates() {
        menuToggleItem.title = L10n.toggleAnimTitle(isPaused: isUserPaused)
        menuLiveItem.state = (!isDemoMode && !isShowcase3 && !isUserPaused) ? .on : .off
        menuDemoItem.state = (isDemoMode && demoLooping && !isUserPaused) ? .on : .off
        menuShowcaseItem.state = (isShowcase3 && !isUserPaused) ? .on : .off
        menuDragItem.state = isDragUnlocked ? .on : .off
        menuDragItem.title = L10n.dragLockTitle(isUnlocked: isDragUnlocked)
        menuFollowItem.state = prefs.followOnlyWhenActive ? .on : .off
        menuHideOnDragItem.state = prefs.hideWhileWindowMoves ? .on : .off
        menuHoverFadeItem.state = prefs.fadeOnMouseHover ? .on : .off
        menuQuitWithAppItem.state = prefs.quitWithAntigravity ? .on : .off
        menuAutoStartItem.state = launchAgent.isEnabled ? .on : .off
        let isAutoSkin = prefs.skinSelectionMode == "auto"
        menuAutoSkinItem.state = isAutoSkin ? .on : .off
        for (id, item) in menuSkinItems {
            item.state = (!isAutoSkin && id == activeSkinId) ? .on : .off
        }
        statusItem.button?.title = hudView.skin.resolvedMenuIcon
        let pct = Int(round(status.progress * 100))
        let tokK = status.tokens / 1000
        let stateTag = isUserPaused ? L10n.statePausedTag : ""
        let resolvedTitle: String
        if status.convId == ContextWatcher.newConvoDraftId {
            resolvedTitle = L10n.newChat
        } else if status.convId == "json:missing" {
            resolvedTitle = L10n.waitingJSON(jsonSource.fileURL.lastPathComponent)
        } else {
            resolvedTitle = status.convTitle
        }
        let label: String
        if !resolvedTitle.isEmpty {
            let trimmed = resolvedTitle.count > 14 ? String(resolvedTitle.prefix(14)) + "…" : resolvedTitle
            label = L10n.sessionLabel(trimmed)
        } else {
            label = L10n.currentSession
        }
        if dataSource.kind == .jsonFile {
            let name = resolvedTitle.isEmpty ? L10n.jsonProgress : resolvedTitle
            menuInfoItem.title = L10n.jsonStatusLine(name: name, pct: pct, pausedTag: stateTag)
        } else {
            menuInfoItem.title = L10n.contextStatusLine(label: label, pct: pct, steps: status.steps, tokK: tokK, pausedTag: stateTag)
        }
        statusItem.button?.alphaValue = isUserPaused ? 0.42 : 1.0
        refreshParadeMenuStates()
    }

    private func tickAnimation(dt: CGFloat) {
        guard isVisible else { return }
        // 高频 DisplayLink 休眠时才由 30Hz 轻量兜底检测窗口移动，杜绝双源竞争
        if !isHighFreqTrackingActive {
            syncWindowFrame(forceFullScan: false)
        }
        guard isVisible && !isHiddenForWindowMove else { return }
        updateHoverAvoidance()
        if isHiddenForHover && panel.alphaValue <= 0.01 {
            return
        }
        hudView.phaseTime += dt

        if isShowcase3 {
            showcaseElapsed += dt
            let t = showcaseElapsed
            hudView.isDemoMode = true
            if t < 0.8 {
                let k = t / 0.8
                hudView.displayProgress = 0.35 * (1.0 - pow(1.0 - k, 3.0))
                hudView.level = .green
                hudView.celebrationTime = 0
            } else if t < 4.3 {
                hudView.displayProgress = 0.35
                hudView.level = .green
                hudView.celebrationTime = 0
            } else if t < 5.1 {
                let k = (t - 4.3) / 0.8
                let e = 1.0 - pow(1.0 - k, 3.0)
                hudView.displayProgress = 0.35 + (0.78 - 0.35) * e
                hudView.level = hudView.displayProgress >= 0.67 ? .yellow : .green
                hudView.celebrationTime = 0
            } else if t < 8.6 {
                hudView.displayProgress = 0.78
                hudView.level = .yellow
                hudView.celebrationTime = 0
            } else if t < 9.3 {
                let k = (t - 8.6) / 0.7
                let e = 1.0 - pow(1.0 - k, 3.0)
                hudView.displayProgress = 0.78 + (1.00 - 0.78) * e
                hudView.level = .yellow
                hudView.celebrationTime = 0
            } else if t < 14.3 {
                hudView.displayProgress = 1.0
                hudView.level = .red
                hudView.celebrationTime += dt
            } else {
                isShowcase3 = false
                hudView.isDemoMode = false
                refreshMenuStates()
            }
            if isShowcase3 {
                hudView.needsDisplay = true
                return
            }
        }

        if isDemoMode {
            demoElapsed += dt
            let runDur: CGFloat = 4.6
            let holdDur: CGFloat = 2.2
            let total = runDur + holdDur
            if !demoLooping && demoElapsed >= total {
                // 单次开场演示结束后平滑切回实时模式
                isDemoMode = false
                hudView.isDemoMode = false
                refreshMenuStates()
            } else {
                let t = demoElapsed.truncatingRemainder(dividingBy: total)
                let p: CGFloat = t < runDur ? (t / runDur) : 1.0
                hudView.isDemoMode = true
                hudView.displayProgress = p
                if p >= 1.0 {
                    hudView.level = .red
                    hudView.celebrationTime += dt
                } else if p >= 0.67 {
                    hudView.level = .yellow
                    hudView.celebrationTime = 0
                } else {
                    hudView.level = .green
                    hudView.celebrationTime = 0
                }
                hudView.needsDisplay = true
                return
            }
        }

        // Smooth easing toward live context progress
        let target = status.progress
        hudView.displayProgress += (target - hudView.displayProgress) * min(1.0, dt * 6.0)
        hudView.level = status.level
        if status.level == .red {
            hudView.celebrationTime += dt
        } else {
            hudView.celebrationTime = 0
        }
        hudView.needsDisplay = true
    }

    func pollContextAsync(syncProgressNow: Bool = false) {
        guard !isPollingContext else { return }
        isPollingContext = true
        let source: ProgressDataSource = dataSource
        pollQueue.async { [weak self] in
            guard let self = self else { return }
            let newStatus = source.poll()
            DispatchQueue.main.async {
                self.isPollingContext = false
                // 轮询期间若已切换数据源，丢弃旧源结果
                guard source === self.dataSource else { return }
                let switchedConv = (newStatus.convId != self.status.convId && !self.status.convId.isEmpty)
                self.status = newStatus
                if switchedConv {
                    self.hudView.celebrationTime = 0
                }
                if syncProgressNow {
                    self.hudView.displayProgress = newStatus.progress
                    self.hudView.level = newStatus.level
                }
                self.refreshMenuStates()
            }
        }
    }

    private func tickPoll() {
        guard shouldRunActivePoll() else {
            updateActiveMonitoringState()
            return
        }
        // 日志读取移至后台线程，避免阻塞主线程窗口跟手
        pollContextAsync()
        if prefs.skinSelectionMode == "auto" {
            let resolved = skinManager.resolveActiveSkin(mode: "auto")
            if resolved.config.id != activeSkinId {
                applyActiveSkin(resolved)
            }
        }
        if !isVisible {
            syncWindowFrame(forceFullScan: true)
        }
    }

    func hidePanelImmediately(clearWindowCache: Bool, resetStablePID: Bool = false) {
        appearSettleWorkItem?.cancel()
        appearSettleWorkItem = nil
        pendingAppearWindowID = 0
        pendingAppearFrame = .zero
        pendingAppearSince = 0
        pauseBurstTracking()
        stopAnimTimer()
        stopMouseDragMonitor()
        isHiddenForWindowMove = false
        isHiddenForHover = false
        hoverInsideSince = 0
        hoverOutsideSince = 0
        if clearWindowCache {
            lastKnownWindowFrame = .zero
            lastStableWindowID = 0
            watcher.invalidateWindowCache()
        }
        if resetStablePID {
            lastStableOwnerPID = 0
        }
        if isVisible || panel.isVisible || panel.alphaValue > 0 {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.0
                panel.animator().alphaValue = 0.0
            }
            panel.alphaValue = 0.0
            panel.orderOut(nil)
            CATransaction.commit()
        }
        isVisible = false
    }

    private func scheduleAppearSettleCheck(after delay: TimeInterval) {
        appearSettleWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self = self, !self.isUserPaused, !self.isVisible else { return }
            self.syncWindowFrame(forceFullScan: true)
        }
        appearSettleWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    func syncWindowFrame(fadeIn: Bool = false, forceFullScan: Bool = false, bypassSettle: Bool = false) {
        if isUserPaused {
            hidePanelImmediately(clearWindowCache: false)
            return
        }
        if prefs.positionMode == .floating {
            applyPanelRect(floatingPanelRect(), ownerPID: 0, windowID: 0, fadeIn: fadeIn, bypassSettle: bypassSettle)
            return
        }
        guard let win = watcher.findAntigravityWindow(forceFullScan: forceFullScan) else {
            hidePanelImmediately(clearWindowCache: true)
            return
        }
        let shouldShow = !prefs.followOnlyWhenActive || win.isFrontmost || isDragUnlocked
        if !shouldShow {
            hidePanelImmediately(clearWindowCache: false)
            return
        }

        // 从隐藏态恢复可见时增加窗口稳定门控：
        // - 冷启动/重启 Antigravity（新 PID）：等 0.65s 让 Electron 首帧绘制稳定再浮现，杜绝“先出进度条残影再出窗口”
        // - 重新打开窗口/取消最小化（新 windowID）：等 0.22s 避开系统展开动画
        // - 已打开窗口间切回（同 PID 且同 windowID）：0 延迟即时恢复
        if !isVisible && !bypassSettle {
            let requiredSettle: TimeInterval
            if win.ownerPID != lastStableOwnerPID {
                requiredSettle = 0.65
            } else if win.windowID != lastStableWindowID {
                requiredSettle = 0.22
            } else {
                requiredSettle = 0.0
            }
            if requiredSettle > 0 {
                let now = CFAbsoluteTimeGetCurrent()
                let samePending = (pendingAppearWindowID == win.windowID) &&
                    abs(win.cocoaFrame.origin.x - pendingAppearFrame.origin.x) < 1.0 &&
                    abs(win.cocoaFrame.origin.y - pendingAppearFrame.origin.y) < 1.0 &&
                    abs(win.cocoaFrame.width - pendingAppearFrame.width) < 1.0 &&
                    abs(win.cocoaFrame.height - pendingAppearFrame.height) < 1.0
                if !samePending {
                    pendingAppearWindowID = win.windowID
                    pendingAppearFrame = win.cocoaFrame
                    pendingAppearSince = now
                    scheduleAppearSettleCheck(after: requiredSettle + 0.03)
                    return
                }
                let elapsed = now - pendingAppearSince
                if elapsed < requiredSettle {
                    scheduleAppearSettleCheck(after: (requiredSettle - elapsed) + 0.03)
                    return
                }
            }
        }

        let hadPrev = lastKnownWindowFrame != .zero
        let winMoved = isVisible && hadPrev && (
            abs(win.cocoaFrame.origin.x - lastKnownWindowFrame.origin.x) >= 0.5 ||
            abs(win.cocoaFrame.origin.y - lastKnownWindowFrame.origin.y) >= 0.5 ||
            abs(win.cocoaFrame.width - lastKnownWindowFrame.width) >= 0.5 ||
            abs(win.cocoaFrame.height - lastKnownWindowFrame.height) >= 0.5
        )
        if win.cocoaFrame != lastKnownWindowFrame {
            lastKnownWindowFrame = win.cocoaFrame
        }

        if winMoved {
            engageBurstTracking()
            if prefs.hideWhileWindowMoves && !isDragUnlocked && isVisible {
                if !isHiddenForWindowMove {
                    isHiddenForWindowMove = true
                    // 窗口刚动即刻透明避让（同时中断可能正在进行的淡入动画），彻底消除跨进程拖动晃动与撕裂
                    NSAnimationContext.runAnimationGroup { ctx in
                        ctx.duration = 0.0
                        panel.animator().alphaValue = 0.0
                    }
                    panel.alphaValue = 0.0
                }
            }
        }

        let w = min(prefs.barWidth, max(360, win.cocoaFrame.width - 80))
        // Default center aligned over chat composer pane (offset right of sidebar, avoiding Hide snow)
        let x = win.cocoaFrame.midX - w / 2.0 + prefs.offsetX
        let y = win.cocoaFrame.minY + prefs.offsetFromBottom
        // 按 0.5pt 对齐 Retina 2x 物理像素，消除 1pt 取整阶梯感
        let newRect = NSRect(
            x: round(x * 2.0) / 2.0,
            y: round(y * 2.0) / 2.0,
            width: round(w),
            height: hudHeight
        )
        applyPanelRect(newRect, ownerPID: win.ownerPID, windowID: win.windowID, fadeIn: fadeIn, bypassSettle: bypassSettle)
    }

    /// 统一落位 + 首次浮现（贴附与自由悬浮两种定位模式共用）
    func applyPanelRect(_ newRect: NSRect, ownerPID: pid_t, windowID: CGWindowID, fadeIn: Bool, bypassSettle: Bool) {
        if panel.frame != newRect {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            if panel.frame.size == newRect.size {
                // 纯平移时仅更新原点，GPU 直接平移图层，避免整帧重绘
                panel.setFrameOrigin(newRect.origin)
            } else {
                panel.setFrame(newRect, display: true)
                hudView.frame = NSRect(origin: .zero, size: newRect.size)
            }
            CATransaction.commit()
        }
        if !isVisible {
            appearSettleWorkItem?.cancel()
            appearSettleWorkItem = nil
            pendingAppearWindowID = 0
            lastStableOwnerPID = ownerPID
            lastStableWindowID = windowID
            isHiddenForWindowMove = false
            hoverInsideSince = 0
            hoverOutsideSince = 0
            let startHoverHidden = prefs.fadeOnMouseHover && !isDragUnlocked && isMouseInHoverZone()
            isHiddenForHover = startHoverHidden
            let useFade = fadeIn || !bypassSettle
            panel.alphaValue = (startHoverHidden || useFade) ? 0.0 : 1.0
            panel.orderFrontRegardless()
            isVisible = true
            ensureAnimTimerRunning()
            updateActiveMonitoringState()
            if !startHoverHidden && useFade {
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = fadeIn ? 0.20 : 0.12
                    panel.animator().alphaValue = 1.0
                }
            }
        }
    }

    @objc private func toggleAnimationVisibility() {
        setAnimationPaused(!isUserPaused)
    }

    private func setAnimationPaused(_ paused: Bool) {
        guard paused != isUserPaused else { return }
        isUserPaused = paused
        if paused {
            stopTimers()
            if isDragUnlocked {
                isDragUnlocked = false
                panel.ignoresMouseEvents = true
                hudView.isDragUnlocked = false
            }
            if isVisible {
                NSAnimationContext.runAnimationGroup({ ctx in
                    ctx.duration = 0.16
                    panel.animator().alphaValue = 0.0
                }, completionHandler: { [weak self] in
                    guard let self = self, self.isUserPaused else { return }
                    self.panel.orderOut(nil)
                    self.panel.alphaValue = 0.0
                    self.isVisible = false
                })
            }
        } else {
            pollContextAsync(syncProgressNow: true)
            startTimers()
            syncWindowFrame(fadeIn: true, forceFullScan: true, bypassSettle: true)
        }
        refreshMenuStates()
    }

    @objc private func triggerSingleDemo() {
        if isUserPaused {
            setAnimationPaused(false)
        }
        isShowcase3 = false
        isDemoMode = true
        demoLooping = false
        demoElapsed = 0.0
        hudView.celebrationTime = 0.0
        hudView.isDemoMode = true
        refreshMenuStates()
    }

    @objc private func switchToLive() {
        if isUserPaused { setAnimationPaused(false) }
        isDemoMode = false
        demoLooping = false
        isShowcase3 = false
        hudView.isDemoMode = false
        refreshMenuStates()
    }

    @objc private func startShowcase3() {
        if isUserPaused { setAnimationPaused(false) }
        isDemoMode = false
        demoLooping = false
        isShowcase3 = true
        showcaseElapsed = 0.0
        hudView.celebrationTime = 0.0
        hudView.isDemoMode = true
        refreshMenuStates()
    }

    @objc private func toggleDemoLoop() {
        if isUserPaused { setAnimationPaused(false) }
        isShowcase3 = false
        if isDemoMode && demoLooping {
            isDemoMode = false
            demoLooping = false
        } else {
            isDemoMode = true
            demoLooping = true
            demoElapsed = 0
        }
        hudView.isDemoMode = isDemoMode
        refreshMenuStates()
    }

    @objc private func toggleDragLock() {
        isDragUnlocked.toggle()
        panel.ignoresMouseEvents = !isDragUnlocked
        hudView.isDragUnlocked = isDragUnlocked
        if isDragUnlocked && isHiddenForHover {
            isHiddenForHover = false
            hoverInsideSince = 0
            hoverOutsideSince = 0
            if isVisible && !isHiddenForWindowMove {
                setPanelHoverAlpha(1.0, duration: 0.14)
            }
        }
        hudView.needsDisplay = true
        syncWindowFrame(forceFullScan: true)
        updateActiveMonitoringState()
        refreshMenuStates()
    }

    @objc private func moveUp() {
        nudgePosition(dx: 0, dy: 8)
    }

    @objc private func moveDown() {
        nudgePosition(dx: 0, dy: -8)
    }

    @objc private func setBarWidth(_ sender: NSMenuItem) {
        prefs.barWidth = CGFloat(sender.tag)
        syncWindowFrame()
    }

    @objc private func resetPos() {
        prefs.reset()
        syncWindowFrame()
    }

    @objc private func toggleFollowActive() {
        prefs.followOnlyWhenActive.toggle()
        syncWindowFrame(forceFullScan: true)
        updateActiveMonitoringState()
        refreshMenuStates()
    }

    @objc private func toggleHideOnDrag() {
        prefs.hideWhileWindowMoves.toggle()
        if !prefs.hideWhileWindowMoves && isHiddenForWindowMove {
            revealAfterWindowMove()
        }
        refreshMenuStates()
    }

    @objc private func toggleHoverFade() {
        prefs.fadeOnMouseHover.toggle()
        hoverInsideSince = 0
        hoverOutsideSince = 0
        if !prefs.fadeOnMouseHover && isHiddenForHover {
            isHiddenForHover = false
            if isVisible && !isHiddenForWindowMove && !isUserPaused {
                setPanelHoverAlpha(1.0, duration: 0.16)
            }
        }
        refreshMenuStates()
    }

    @objc private func toggleQuitWithAntigravity() {
        let next = !prefs.quitWithAntigravity
        prefs.quitWithAntigravity = next
        if next && launchAgent.isEnabled {
            _ = launchAgent.setEnabled(false)
        }
        refreshMenuStates()
    }

    @objc private func toggleAutoStart() {
        let next = !launchAgent.isEnabled
        if launchAgent.setEnabled(next) && next {
            prefs.quitWithAntigravity = false
        }
        refreshMenuStates()
    }

    @objc func selectAutoSkin() {
        prefs.skinSelectionMode = "auto"
        let resolved = skinManager.resolveActiveSkin(mode: "auto")
        applyActiveSkin(resolved)
    }

    @objc func selectManualSkin(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String,
              let target = skinManager.skin(withId: id) else { return }
        prefs.skinSelectionMode = id
        applyActiveSkin(target)
    }

    @objc private func cycleSkin() {
        let nextId = skinManager.nextSkinId(after: activeSkinId)
        guard let target = skinManager.skin(withId: nextId) else { return }
        prefs.skinSelectionMode = nextId
        applyActiveSkin(target)
    }

    func applyActiveSkin(_ loaded: LoadedSkin) {
        activeSkinId = loaded.config.id
        hudView.applySkin(
            loaded.config,
            sprite: loaded.sprite,
            goalSprite: loaded.goalSprite,
            tailSprite: loaded.tailSprite,
            frontWingSprite: loaded.frontWingSprite,
            abdomenSprite: loaded.abdomenSprite,
            mountSprite: loaded.mountSprite,
            limbSprites: loaded.limbSprites,
            skinDirectory: loaded.directory
        )
        hudView.celebrationTime = 0.0
        refreshMenuStates()
        fputs("Active skin switched to: \(loaded.config.id) (\(loaded.config.name)), mode=\(prefs.skinSelectionMode)\n", stderr)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
