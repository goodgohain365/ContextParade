import AppKit
import Foundation

/// 进度数据源协议：任何可周期产出 ContextStatus 的来源（Antigravity 会话 / 通用 JSON 文件 / 未来更多）
protocol ProgressDataSource: AnyObject {
    var kind: DataSourceKind { get }
    var displayName: String { get }
    /// 在后台轮询线程调用，需保持轻量（mtime 预检，无变化直接返回缓存）
    func poll() -> ContextStatus
}

/// 默认源：沿用 ContextWatcher 的 Antigravity 会话 transcript 解析逻辑
extension ContextWatcher: ProgressDataSource {
    var kind: DataSourceKind { .antigravity }
    var displayName: String { L10n.sourceAntigravity }
    func poll() -> ContextStatus { pollContext() }
}

/// 通用 JSON 文件源：监听 ~/.config/contextparade/progress.json
/// 支持字段：progress（0–1，或 >1 时按 0–100 百分比解析）、level（green/yellow/red，可省略按进度推导）、label（菜单显示名）
/// 可选字段：steps、tokens
final class JSONFileProgressSource: ProgressDataSource {
    let kind: DataSourceKind = .jsonFile
    var displayName: String { L10n.sourceJSONShort(fileURL.lastPathComponent) }
    let fileURL: URL

    private var lastMtime: Date = .distantPast
    private var lastSize: Int64 = -1
    private var cached = ContextStatus()
    private var hasLoaded = false

    init(fileURL: URL = AppPaths.progressJSONFile) {
        self.fileURL = fileURL
    }

    /// 首次切换到 JSON 源时若文件不存在，写入示例文件方便用户/脚本对接
    func ensureSampleFileExists() {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: fileURL.path) else { return }
        AppPaths.ensureDirectory(fileURL.deletingLastPathComponent())
        let sample = "{\n  \"progress\": 0.0,\n  \"level\": \"green\",\n  \"label\": \"ContextParade\"\n}\n"
        try? sample.write(to: fileURL, atomically: true, encoding: .utf8)
        fputs("JSONFileProgressSource: created sample \(fileURL.path)\n", stderr)
    }

    func poll() -> ContextStatus {
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: fileURL.path),
              let mtime = attrs[.modificationDate] as? Date,
              let size = (attrs[.size] as? NSNumber)?.int64Value else {
            if !hasLoaded || lastSize != -1 {
                hasLoaded = true
                lastSize = -1
                lastMtime = .distantPast
                cached = ContextStatus(progress: 0, convId: "json:missing", convTitle: L10n.waitingJSON(fileURL.lastPathComponent), level: .green)
            }
            return cached
        }
        if hasLoaded && mtime == lastMtime && size == lastSize { return cached }

        guard let data = try? Data(contentsOf: fileURL),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            // 写入过程中的半截文件：保留上一帧，下次 mtime 变化再解析
            return cached
        }
        hasLoaded = true
        lastMtime = mtime
        lastSize = size

        var p = Self.number(obj["progress"]) ?? 0
        if p > 1.0 { p /= 100.0 }
        let clamped = CGFloat(min(max(p, 0.0), 1.0))
        let level = Self.parseLevel(obj["level"]) ?? (clamped >= 1.0 ? .red : (clamped >= 0.67 ? .yellow : .green))
        let label = (obj["label"] as? String) ?? ""

        cached = ContextStatus(
            progress: clamped,
            steps: Int(Self.number(obj["steps"]) ?? 0),
            tokens: Int(Self.number(obj["tokens"]) ?? 0),
            fileBytes: size,
            convId: "json:" + label,
            convTitle: label,
            level: level
        )
        fputs(String(format: "JSONFileProgressSource: parsed progress=%.3f level=%@ label=\"%@\"\n",
                     Double(clamped), String(describing: level), label), stderr)
        return cached
    }

    private static func number(_ v: Any?) -> Double? {
        if let n = v as? NSNumber { return n.doubleValue }
        if let s = v as? String { return Double(s.replacingOccurrences(of: "%", with: "")) }
        return nil
    }

    private static func parseLevel(_ v: Any?) -> TrafficLevel? {
        if let n = v as? NSNumber { return TrafficLevel(rawValue: n.intValue) }
        switch (v as? String)?.lowercased() {
        case "green", "ok", "safe": return .green
        case "yellow", "warn", "warning": return .yellow
        case "red", "danger", "critical", "full": return .red
        default: return nil
        }
    }
}
