import Foundation

/// ContextParade 统一品牌与运行时路径（禁止硬编码任何本机用户路径）
enum AppPaths {
    static let appName = "ContextParade"
    static let bundleIdentifier = "com.contextparade.app"
    static let prefsSuiteName = "com.contextparade.prefs"
    static let legacyDefaultsDomain = "ContextSledHUD"

    private static var fm: FileManager { FileManager.default }
    private static var home: URL { fm.homeDirectoryForCurrentUser }

    /// ~/Library/Application Support/ContextParade
    static var userSupportDir: URL {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? home.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent(appName, isDirectory: true)
    }

    /// ~/Library/Application Support/ContextParade/skins（用户自定义皮肤，同 ID 覆盖内置）
    static var userSkinsDir: URL {
        userSupportDir.appendingPathComponent("skins", isDirectory: true)
    }

    /// 通用 JSON 进度文件：~/.config/contextparade/progress.json（可用环境变量 CONTEXTPARADE_PROGRESS_FILE 覆盖）
    static var progressJSONFile: URL {
        if let env = ProcessInfo.processInfo.environment["CONTEXTPARADE_PROGRESS_FILE"], !env.isEmpty {
            return URL(fileURLWithPath: (env as NSString).expandingTildeInPath)
        }
        return home.appendingPathComponent(".config/contextparade/progress.json")
    }

    /// 可执行文件所在目录的上一级（bin/ContextParade → 项目根）
    static var executableBaseDir: URL {
        URL(fileURLWithPath: Bundle.main.executablePath ?? CommandLine.arguments[0])
            .resolvingSymlinksInPath()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    /// 内置皮肤候选根目录（按优先级）：Bundle.main/Resources/skins → 可执行上级 ./skins → 当前工作目录 ./skins
    static var builtinSkinsRoots: [URL] {
        var candidates: [URL] = []
        if let res = Bundle.main.resourceURL {
            candidates.append(res.appendingPathComponent("skins", isDirectory: true))
        }
        candidates.append(executableBaseDir.appendingPathComponent("skins", isDirectory: true))
        candidates.append(URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("skins", isDirectory: true))
        var seen = Set<String>()
        var out: [URL] = []
        for url in candidates {
            let p = url.standardizedFileURL.resolvingSymlinksInPath().path
            var isDir: ObjCBool = false
            guard !seen.contains(p), fm.fileExists(atPath: p, isDirectory: &isDir), isDir.boolValue else { continue }
            seen.insert(p)
            out.append(URL(fileURLWithPath: p, isDirectory: true))
        }
        return out
    }

    @discardableResult
    static func ensureDirectory(_ url: URL) -> Bool {
        do {
            try fm.createDirectory(at: url, withIntermediateDirectories: true)
            return true
        } catch {
            fputs("AppPaths: failed to create \(url.path): \(error)\n", stderr)
            return false
        }
    }
}
