import AppKit
import CoreGraphics
import Foundation
import SQLite3

final class ContextWatcher {
    // 2026-12-10 省 Token 刻度档（对齐 GEMINI.md 80k/~20轮早预警，120k 冲线必换会话）
    private let yellowSteps: Double = 55
    private let redSteps: Double = 85
    private let yellowTokens: Double = 80_000
    private let redTokens: Double = 120_000
    private let yellowBytes: Double = 1_000_000
    private let redBytes: Double = 1_600_000

    private let antigravityURL: URL = {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".gemini/antigravity")
    }()
    private var brainURL: URL { antigravityURL.appendingPathComponent("brain") }
    private var annotationsURL: URL { antigravityURL.appendingPathComponent("annotations") }
    private var presenceURL: URL { antigravityURL.appendingPathComponent("presence") }
    private var summariesDBURL: URL { antigravityURL.appendingPathComponent("conversation_summaries.db") }
    private let appStorageURL: URL = {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Antigravity/app_storage.json")
    }()

    static let newConvoDraftId = "__new_conversation_draft__"
    private var appStorageInitialized = false
    private var lastAppStorageMtime: TimeInterval = -1
    private var lastHomeGreetingNext: String?
    private var lastNewConvoProject: String?
    private var lastNewConvoMagicWorkspace: String?
    private var lastNewConvoSignalTime: TimeInterval = -1
    private var lastObservedAppPID: pid_t = 0
    private var lastObservedAppLaunchTime: TimeInterval = -1

    private var lastConvId: String = ""
    private var lastPath: String = ""
    private var lastMtime: Date = .distantPast
    private var lastSize: Int64 = -1
    private var cachedStatus = ContextStatus()

    private var lastSummariesStamp: TimeInterval = -1
    private var cachedRecentInputs: [(convId: String, title: String, inputTime: TimeInterval)] = []

    private struct ActiveConversation {
        let convId: String
        let title: String
        let source: String
    }

    func pollContext() -> ContextStatus {
        guard let active = resolveActiveConversation() else { return cachedStatus }
        let switched = (active.convId != lastConvId)

        if active.convId == Self.newConvoDraftId {
            if switched || lastPath != "" || cachedStatus.progress != 0.0 || cachedStatus.convTitle != active.title {
                lastConvId = active.convId
                lastPath = ""
                lastMtime = .distantPast
                lastSize = -1
                cachedStatus = ContextStatus(
                    progress: 0.0,
                    steps: 0,
                    tokens: 0,
                    fileBytes: 0,
                    convId: active.convId,
                    convTitle: active.title,
                    level: .green
                )
                if switched {
                    fputs("Active conversation switched [\(active.source)]: new conversation draft -> 0%\n", stderr)
                }
            }
            return cachedStatus
        }

        let logURL = brainURL
            .appendingPathComponent(active.convId)
            .appendingPathComponent(".system_generated/logs/transcript.jsonl")
        let fm = FileManager.default

        guard let attrs = try? fm.attributesOfItem(atPath: logURL.path),
              let mtime = attrs[.modificationDate] as? Date,
              let sizeNum = attrs[.size] as? NSNumber else {
            // 新开空对话尚未生成 transcript.jsonl：立即归零显示，不滞留在旧会话进度
            if switched || lastPath != "" || cachedStatus.convTitle != active.title {
                lastConvId = active.convId
                lastPath = ""
                lastMtime = .distantPast
                lastSize = -1
                cachedStatus = ContextStatus(
                    progress: 0.0,
                    steps: 0,
                    tokens: 0,
                    fileBytes: 0,
                    convId: active.convId,
                    convTitle: active.title,
                    level: .green
                )
                if switched {
                    fputs("Active conversation switched [\(active.source)]: \(active.convId.prefix(8)) (\(active.title)) -> 0% (new/empty)\n", stderr)
                }
            }
            return cachedStatus
        }

        let fileSize = sizeNum.int64Value
        if !switched && logURL.path == lastPath && mtime == lastMtime && fileSize == lastSize && cachedStatus.convTitle == active.title {
            return cachedStatus
        }
        lastConvId = active.convId
        lastPath = logURL.path
        lastMtime = mtime
        lastSize = fileSize

        var steps = 0
        var latestTokens = 0
        var effectiveBytes: Int64 = 0
        var hasCheckpoint = false
        if let content = try? String(contentsOfFile: logURL.path, encoding: .utf8) {
            for line in content.split(separator: "\n", omittingEmptySubsequences: true) {
                let lineBytes = Int64(line.utf8.count)
                if line.contains("\"CHECKPOINT\""),
                   let data = line.data(using: .utf8),
                   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   (obj["type"] as? String) == "CHECKPOINT" {
                    // /compact 追加 CHECKPOINT：上下文从压缩后的摘要重新起算
                    hasCheckpoint = true
                    steps = 1
                    latestTokens = obj["output_tokens"] as? Int ?? 0
                    effectiveBytes = lineBytes
                    continue
                }
                steps += 1
                effectiveBytes += lineBytes
                if line.contains("\"PLANNER_RESPONSE\"") && line.contains("\"input_tokens\""),
                   let data = line.data(using: .utf8),
                   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    let inp = obj["input_tokens"] as? Int ?? 0
                    let cache = obj["cache_read_tokens"] as? Int ?? 0
                    let total = inp + cache
                    if total > 0 { latestTokens = total }
                }
            }
        }
        let measuredBytes = hasCheckpoint ? effectiveBytes : fileSize

        let rStep = Double(steps) / redSteps
        let rTok = Double(latestTokens) / redTokens
        let rByte = Double(measuredBytes) / redBytes
        let rawProg = max(rStep, max(rTok, rByte))
        let clamped = CGFloat(min(max(rawProg, 0.0), 1.0))

        let level: TrafficLevel
        if Double(steps) >= redSteps || Double(latestTokens) >= redTokens || Double(measuredBytes) >= redBytes {
            level = .red
        } else if Double(steps) >= yellowSteps || Double(latestTokens) >= yellowTokens || Double(measuredBytes) >= yellowBytes {
            level = .yellow
        } else {
            level = .green
        }

        cachedStatus = ContextStatus(
            progress: clamped,
            steps: steps,
            tokens: latestTokens,
            fileBytes: measuredBytes,
            convId: active.convId,
            convTitle: active.title,
            level: level
        )
        if switched {
            let pct = Int(round(clamped * 100))
            fputs("Active conversation switched [\(active.source)]: \(active.convId.prefix(8)) (\(active.title)) -> \(pct)% (\(steps) steps, \(latestTokens / 1000)k tok)\n", stderr)
        }
        return cachedStatus
    }

    /// 识别用户当前正在查看/交互的会话（点击旧会话即刻切换，同时兼容新开空对话与防后台任务抢占）
    private func resolveActiveConversation() -> ActiveConversation? {
        var bestId = ""
        var bestScore: TimeInterval = -1
        var bestTieMtime: TimeInterval = -1
        var bestTitle = ""
        var bestSource = ""

        // 1) 主信号：annotations/*.pbtxt 中的 last_user_view_time（点击任意旧/新会话均即时刷新）
        if let ann = findMostRecentlyViewedAnnotation() {
            bestId = ann.convId
            bestScore = ann.viewTime
            bestTieMtime = ann.fileMtime
            bestTitle = ann.title
            bestSource = "annotation"
        }

        // 2) 新对话即时信号：presence/*.lock（刚点开新对话、尚未产生 annotation 之前即创建）
        if let pres = findMostRecentPresenceLock(), pres.mtime > bestScore {
            bestId = pres.convId
            bestScore = pres.mtime
            bestTieMtime = pres.mtime
            bestTitle = readAnnotationTitle(for: pres.convId) ?? ""
            bestSource = "presence"
        }

        // 3) 交互输入信号：conversation_summaries.db 的 last_user_input_time（仅限存在 presence/*.lock 的顶层会话，防止后台定时任务/子代理抢占）
        let fm = FileManager.default
        for item in fetchRecentUserInputs() {
            let lockPath = presenceURL.appendingPathComponent("\(item.convId).lock").path
            guard fm.fileExists(atPath: lockPath) else { continue }
            if item.convId == bestId && bestTitle.isEmpty && !item.title.isEmpty {
                bestTitle = item.title
            }
            if item.inputTime > bestScore {
                bestId = item.convId
                bestScore = item.inputTime
                bestTieMtime = item.inputTime
                bestTitle = !item.title.isEmpty ? item.title : (readAnnotationTitle(for: item.convId) ?? "")
                bestSource = "user_input"
            }
        }

        // 4) 新对话草稿页 / 首页欢迎页检测（尚未发送首条消息前无 UUID，通过 app_storage 首页问候轮换/选项目及冷启动时间归零）
        let newConvo = detectNewConversationSignal()
        if newConvo.time > bestScore + 0.05 {
            return ActiveConversation(
                convId: Self.newConvoDraftId,
                title: L10n.newChat,
                source: newConvo.source
            )
        }

        if !bestId.isEmpty {
            _ = bestTieMtime
            return ActiveConversation(convId: bestId, title: bestTitle, source: bestSource)
        }

        // 5) 兜底：无 annotations/presence 目录时退化为最近修改的 transcript.jsonl
        if let fallback = findMostRecentTranscript() {
            return ActiveConversation(convId: fallback.convId, title: "", source: "fallback_transcript")
        }
        return nil
    }

    private func detectNewConversationSignal() -> (time: TimeInterval, source: String) {
        // 4a) Antigravity 冷启动时间：冷启动默认进入新对话首页，在用户点击历史会话或发送消息前保持 0% 初始态
        if let app = findActiveAntigravityApp() {
            if app.processIdentifier != lastObservedAppPID {
                lastObservedAppPID = app.processIdentifier
                lastObservedAppLaunchTime = app.launchDate?.timeIntervalSince1970 ?? -1
            }
        } else {
            lastObservedAppPID = 0
            lastObservedAppLaunchTime = -1
        }

        // 4b) 监听 app_storage.json 中的新对话页状态键变化（极轻量 mtime 预检，无变动不解析 JSON）
        refreshAppStorageNewConvoSignal()

        if lastNewConvoSignalTime >= lastObservedAppLaunchTime {
            return (lastNewConvoSignalTime, "new_convo_home")
        }
        return (lastObservedAppLaunchTime, "app_launch_home")
    }

    private func refreshAppStorageNewConvoSignal() {
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: appStorageURL.path),
              let mdate = attrs[.modificationDate] as? Date else { return }
        let mtime = mdate.timeIntervalSince1970
        if mtime == lastAppStorageMtime { return }

        guard let data = try? Data(contentsOf: appStorageURL),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            lastAppStorageMtime = mtime
            return
        }

        let greeting = dict["agy.homeGreeting.next"].map { String(describing: $0) }
        let project = dict["new-convo-last-selected-project"].map { String(describing: $0) }
        let magic = dict["new-convo-magic-workspace-selected"].map { String(describing: $0) }

        if !appStorageInitialized {
            appStorageInitialized = true
            lastHomeGreetingNext = greeting
            lastNewConvoProject = project
            lastNewConvoMagicWorkspace = magic
            lastAppStorageMtime = mtime
            return
        }

        let greetingChanged = (greeting != nil && greeting != lastHomeGreetingNext)
        let projectChanged = (project != nil && project != lastNewConvoProject)
        let magicChanged = (magic != nil && magic != lastNewConvoMagicWorkspace)

        if greetingChanged || projectChanged || magicChanged {
            lastNewConvoSignalTime = mtime
            fputs("Detected new-conversation draft signal (greetingChanged=\(greetingChanged), projectChanged=\(projectChanged), magicChanged=\(magicChanged))\n", stderr)
        }

        lastHomeGreetingNext = greeting
        lastNewConvoProject = project
        lastNewConvoMagicWorkspace = magic
        lastAppStorageMtime = mtime
    }

    private func findMostRecentlyViewedAnnotation() -> (convId: String, viewTime: TimeInterval, fileMtime: TimeInterval, title: String)? {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: annotationsURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        var recentFiles: [(url: URL, mtime: TimeInterval)] = []
        recentFiles.reserveCapacity(entries.count)
        for url in entries where url.pathExtension == "pbtxt" {
            let mtime = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate?.timeIntervalSince1970) ?? 0
            recentFiles.append((url, mtime))
        }
        guard !recentFiles.isEmpty else { return nil }
        recentFiles.sort { $0.mtime > $1.mtime }

        var best: (convId: String, viewTime: TimeInterval, fileMtime: TimeInterval, title: String)? = nil
        // 仅解析最近改动的 12 个 .pbtxt（规避仅修改 pinned/archived 而未查看的情况）
        for item in recentFiles.prefix(12) {
            guard let text = try? String(contentsOf: item.url, encoding: .utf8),
                  let viewTime = parseLastUserViewTime(from: text) else { continue }
            let convId = item.url.deletingPathExtension().lastPathComponent
            let title = parsePbtxtTitle(from: text) ?? ""
            if let cur = best {
                if viewTime > cur.viewTime || (viewTime == cur.viewTime && item.mtime > cur.fileMtime) {
                    best = (convId, viewTime, item.mtime, title)
                }
            } else {
                best = (convId, viewTime, item.mtime, title)
            }
        }
        return best
    }

    private func findMostRecentPresenceLock() -> (convId: String, mtime: TimeInterval)? {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: presenceURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        var best: (convId: String, mtime: TimeInterval)? = nil
        for url in entries where url.pathExtension == "lock" {
            let mtime = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate?.timeIntervalSince1970) ?? 0
            guard mtime > 0 else { continue }
            if best == nil || mtime > best!.mtime {
                best = (url.deletingPathExtension().lastPathComponent, mtime)
            }
        }
        return best
    }

    private func readAnnotationTitle(for convId: String) -> String? {
        let url = annotationsURL.appendingPathComponent("\(convId).pbtxt")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return parsePbtxtTitle(from: text)
    }

    private func parseLastUserViewTime(from text: String) -> TimeInterval? {
        guard let anchor = text.range(of: "last_user_view_time:") else { return nil }
        let tail = text[anchor.upperBound...]
        guard let openBrace = tail.firstIndex(of: "{"),
              let closeBrace = tail[openBrace...].firstIndex(of: "}") else { return nil }
        let block = tail[tail.index(after: openBrace)..<closeBrace]

        guard let sec = extractIntField("seconds:", in: block) else { return nil }
        let nanos = extractIntField("nanos:", in: block) ?? 0
        return Double(sec) + Double(nanos) / 1_000_000_000.0
    }

    private func extractIntField(_ key: String, in slice: Substring) -> Int64? {
        guard let r = slice.range(of: key) else { return nil }
        var idx = r.upperBound
        while idx < slice.endIndex && slice[idx].isWhitespace {
            idx = slice.index(after: idx)
        }
        let start = idx
        while idx < slice.endIndex && slice[idx].isNumber {
            idx = slice.index(after: idx)
        }
        guard start < idx else { return nil }
        return Int64(slice[start..<idx])
    }

    private func parsePbtxtTitle(from text: String) -> String? {
        guard let anchor = text.range(of: "title:") else { return nil }
        let tail = text[anchor.upperBound...]
        guard let firstQuote = tail.firstIndex(of: "\"") else { return nil }
        var idx = tail.index(after: firstQuote)
        var out = ""
        var escaped = false
        while idx < tail.endIndex {
            let ch = tail[idx]
            if escaped {
                switch ch {
                case "\"": out.append("\"")
                case "\\": out.append("\\")
                case "n": out.append(" ")
                case "t": out.append(" ")
                default: out.append(ch)
                }
                escaped = false
            } else if ch == "\\" {
                escaped = true
            } else if ch == "\"" {
                return out
            } else {
                out.append(ch)
            }
            idx = tail.index(after: idx)
        }
        return nil
    }

    private func fetchRecentUserInputs() -> [(convId: String, title: String, inputTime: TimeInterval)] {
        let fm = FileManager.default
        let dbPath = summariesDBURL.path
        guard fm.fileExists(atPath: dbPath) else { return [] }

        let dbMtime = ((try? fm.attributesOfItem(atPath: dbPath)[.modificationDate] as? Date)?.timeIntervalSince1970) ?? 0
        let walMtime = ((try? fm.attributesOfItem(atPath: dbPath + "-wal")[.modificationDate] as? Date)?.timeIntervalSince1970) ?? 0
        let stamp = max(dbMtime, walMtime)
        if stamp == lastSummariesStamp && stamp > 0 {
            return cachedRecentInputs
        }

        var db: OpaquePointer?
        guard sqlite3_open_v2(dbPath, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let handle = db else {
            if let handle = db { sqlite3_close(handle) }
            return cachedRecentInputs
        }
        defer { sqlite3_close(handle) }
        sqlite3_busy_timeout(handle, 50)

        let sql = """
        SELECT conversation_id, title, last_user_input_time
        FROM conversation_summaries
        WHERE parent_conversation_id = ''
        ORDER BY last_user_input_time DESC
        LIMIT 5;
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK, let statement = stmt else {
            return cachedRecentInputs
        }
        defer { sqlite3_finalize(statement) }

        var results: [(convId: String, title: String, inputTime: TimeInterval)] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let cidPtr = sqlite3_column_text(statement, 0),
                  let tsPtr = sqlite3_column_text(statement, 2) else { continue }
            let cid = String(cString: cidPtr)
            let title = sqlite3_column_text(statement, 1).map { String(cString: $0) } ?? ""
            let tsStr = String(cString: tsPtr)
            if let ts = parseSQLiteTimestamp(tsStr) {
                results.append((cid, title, ts))
            }
        }
        lastSummariesStamp = stamp
        cachedRecentInputs = results
        return results
    }

    private func parseSQLiteTimestamp(_ s: String) -> TimeInterval? {
        // 示例："2026-12-04 10:15:59.992336+00:00" 或 "2026-12-04 10:15:59+00:00"
        if s.hasPrefix("0001-") { return nil }
        let chars = Array(s)
        guard chars.count >= 19 else { return nil }
        guard let year = Int(String(chars[0..<4])),
              let month = Int(String(chars[5..<7])),
              let day = Int(String(chars[8..<10])),
              let hour = Int(String(chars[11..<13])),
              let minute = Int(String(chars[14..<16])),
              let second = Int(String(chars[17..<19])),
              year >= 2000 else { return nil }

        var idx = 19
        var frac: Double = 0
        if idx < chars.count && chars[idx] == "." {
            idx += 1
            let start = idx
            while idx < chars.count && chars[idx].isNumber {
                idx += 1
            }
            if idx > start, let num = Double(String(chars[start..<idx])) {
                frac = num / pow(10.0, Double(idx - start))
            }
        }

        var tzOffsetSec = 0
        if idx < chars.count && (chars[idx] == "+" || chars[idx] == "-") {
            let sign = chars[idx] == "+" ? 1 : -1
            let rest = String(chars[(idx + 1)...]).replacingOccurrences(of: ":", with: "")
            if rest.count >= 4,
               let tzh = Int(rest.prefix(2)),
               let tzm = Int(rest.dropFirst(2).prefix(2)) {
                tzOffsetSec = sign * (tzh * 3600 + tzm * 60)
            }
        }

        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        comps.second = second
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let date = cal.date(from: comps) else { return nil }
        return date.timeIntervalSince1970 - Double(tzOffsetSec) + frac
    }

    private func findMostRecentTranscript() -> (path: String, convId: String, mtime: Date, size: Int64)? {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: brainURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        var best: (path: String, convId: String, mtime: Date, size: Int64)? = nil
        for dir in entries {
            let logURL = dir.appendingPathComponent(".system_generated/logs/transcript.jsonl")
            guard let attrs = try? fm.attributesOfItem(atPath: logURL.path),
                  let mtime = attrs[.modificationDate] as? Date,
                  let sizeNum = attrs[.size] as? NSNumber else { continue }
            if best == nil || mtime > best!.mtime {
                best = (logURL.path, dir.lastPathComponent, mtime, sizeNum.int64Value)
            }
        }
        return best
    }

    struct WindowInfo {
        let windowID: CGWindowID
        let ownerPID: pid_t
        let cocoaFrame: NSRect
        let isFrontmost: Bool
    }

    private var trackedWindowID: CGWindowID = 0
    private var trackedOwnerPID: pid_t = 0
    private var cachedPrimaryHeight: CGFloat = NSScreen.screens.first?.frame.height ?? 982.0

    func refreshScreenMetrics() {
        if let h = NSScreen.screens.first?.frame.height {
            cachedPrimaryHeight = h
        }
    }

    func invalidateWindowCache() {
        trackedWindowID = 0
        trackedOwnerPID = 0
    }

    struct AntigravityAppState {
        let isRunning: Bool
        let isVisible: Bool
        let isFrontmost: Bool
    }

    func antigravityAppState() -> AntigravityAppState {
        for app in NSWorkspace.shared.runningApplications {
            guard app.activationPolicy == .regular,
                  let name = app.localizedName,
                  name.localizedCaseInsensitiveContains("Antigravity"),
                  !app.isTerminated else { continue }
            let visible = !app.isHidden && app.isFinishedLaunching
            let front = visible && isAntigravityFrontmost(app: app)
            return AntigravityAppState(isRunning: true, isVisible: visible, isFrontmost: front)
        }
        return AntigravityAppState(isRunning: false, isVisible: false, isFrontmost: false)
    }

    /// 获取当前正在运行且未隐藏、未退出、已完成启动的主 Antigravity 进程
    private func findActiveAntigravityApp() -> NSRunningApplication? {
        for app in NSWorkspace.shared.runningApplications {
            guard app.activationPolicy == .regular,
                  let name = app.localizedName,
                  name.localizedCaseInsensitiveContains("Antigravity") else { continue }
            guard !app.isTerminated, !app.isHidden, app.isFinishedLaunching else { continue }
            return app
        }
        return nil
    }

    private func isAntigravityFrontmost(app: NSRunningApplication) -> Bool {
        if app.isActive { return true }
        let front = NSWorkspace.shared.frontmostApplication
        let selfPID = ProcessInfo.processInfo.processIdentifier
        return front?.processIdentifier == app.processIdentifier || front?.processIdentifier == selfPID
    }

    private func parseWindowBounds(_ w: [String: Any]) -> NSRect? {
        guard let bDict = w[kCGWindowBounds as String] as? [String: CGFloat],
              let x = bDict["X"], let y = bDict["Y"],
              let width = bDict["Width"], let height = bDict["Height"],
              width > 400, height > 300 else { return nil }
        // CGWindow uses top-left origin on primary display; convert to Cocoa bottom-left
        return NSRect(x: x, y: cachedPrimaryHeight - y - height, width: width, height: height)
    }

    /// 极速单窗口查询（实测 ~0.1ms，比全量扫描快 ~280 倍），严格校验 PID/可见性/透明度防残影
    private func queryTrackedWindowFast(appPID: pid_t, isFront: Bool) -> WindowInfo? {
        guard trackedWindowID != 0,
              trackedOwnerPID == appPID,
              let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], trackedWindowID) as? [[String: Any]],
              let w = list.first else { return nil }
        let ownerPID = (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? -1
        let layer = w[kCGWindowLayer as String] as? Int ?? -1
        let isOnscreen = (w[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false
        let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 0.0
        guard ownerPID == appPID,
              layer == 0,
              isOnscreen,
              alpha >= 0.95,
              let rect = parseWindowBounds(w) else {
            return nil
        }
        return WindowInfo(windowID: trackedWindowID, ownerPID: appPID, cocoaFrame: rect, isFrontmost: isFront)
    }

    func findAntigravityWindow(forceFullScan: Bool = false) -> WindowInfo? {
        guard let app = findActiveAntigravityApp() else {
            invalidateWindowCache()
            return nil
        }
        let appPID = app.processIdentifier
        let isFront = isAntigravityFrontmost(app: app)
        if !forceFullScan, let fast = queryTrackedWindowFast(appPID: appPID, isFront: isFront) {
            return fast
        }

        refreshScreenMetrics()
        guard let list = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            invalidateWindowCache()
            return nil
        }

        // list 按 Z-order 从前到后排列：优先选最靠前且不透明的主窗口，找不到再退化为面积最大的窗口
        var frontMain: (id: CGWindowID, rect: NSRect)? = nil
        var bestFallback: (id: CGWindowID, rect: NSRect, area: CGFloat)? = nil

        for w in list {
            let ownerPID = (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? -1
            let layer = w[kCGWindowLayer as String] as? Int ?? -1
            let isOnscreen = (w[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 0.0
            guard ownerPID == appPID,
                  layer == 0,
                  isOnscreen,
                  alpha >= 0.95,
                  let wid = (w[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let rect = parseWindowBounds(w) else { continue }

            if frontMain == nil && rect.width > 500 && rect.height > 350 {
                frontMain = (wid, rect)
            }
            let area = rect.width * rect.height
            if bestFallback == nil || area > bestFallback!.area {
                bestFallback = (wid, rect, area)
            }
        }

        if let chosen = frontMain {
            trackedWindowID = chosen.id
            trackedOwnerPID = appPID
            return WindowInfo(windowID: chosen.id, ownerPID: appPID, cocoaFrame: chosen.rect, isFrontmost: isFront)
        }
        if let fb = bestFallback {
            trackedWindowID = fb.id
            trackedOwnerPID = appPID
            return WindowInfo(windowID: fb.id, ownerPID: appPID, cocoaFrame: fb.rect, isFrontmost: isFront)
        }
        invalidateWindowCache()
        return nil
    }
}
