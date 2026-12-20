import Foundation

final class LaunchAgentManager {
    static let label = "com.contextparade.agent"
    static let legacyLabel = "com.contextsledhud.agent"

    private var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(Self.label).plist")
    }

    private var legacyPlistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(Self.legacyLabel).plist")
    }

    var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    /// 品牌升级迁移：若仅存在旧 ContextSledHUD 自启动项，则换装为新 label（不 bootout，避免杀掉当前进程）
    func migrateLegacyIfNeeded() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: legacyPlistURL.path) else { return }
        let uid = getuid()
        if installPlist(bootstrapNow: false) {
            _ = runLaunchctl(["disable", "gui/\(uid)/\(Self.legacyLabel)"])
            try? fm.removeItem(at: legacyPlistURL)
            fputs("LaunchAgentManager: migrated legacy autostart -> \(Self.label)\n", stderr)
        }
    }

    @discardableResult
    func setEnabled(_ enabled: Bool) -> Bool {
        if enabled {
            return installPlist(bootstrapNow: false)
        } else {
            return removePlist()
        }
    }

    @discardableResult
    func installPlist(bootstrapNow: Bool) -> Bool {
        let fm = FileManager.default
        let dir = plistURL.deletingLastPathComponent()
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        } catch {
            fputs("LaunchAgentManager: failed to create LaunchAgents dir: \(error)\n", stderr)
            return false
        }

        let isAppBundle = Bundle.main.bundleURL.pathExtension.lowercased() == "app"
        let execURL = (Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0]))
            .resolvingSymlinksInPath()
        let execPath = execURL.path
        let workDir: String
        if isAppBundle {
            workDir = Bundle.main.bundleURL.deletingLastPathComponent().path
        } else {
            workDir = execURL
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .path
        }

        var plist: [String: Any] = [
            "Label": Self.label,
            "ProgramArguments": [execPath, "--live"],
            "WorkingDirectory": workDir,
            "RunAtLoad": true,
            "KeepAlive": ["Crashed": true],
            "ProcessType": "Interactive",
            "StandardOutPath": "/tmp/contextparade.log",
            "StandardErrorPath": "/tmp/contextparade.log",
        ]
        if isAppBundle {
            plist["AssociatedBundleIdentifiers"] = [AppPaths.bundleIdentifier]
        }

        do {
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try data.write(to: plistURL, options: .atomic)
        } catch {
            fputs("LaunchAgentManager: failed to write plist: \(error)\n", stderr)
            return false
        }

        let uid = getuid()
        _ = runLaunchctl(["enable", "gui/\(uid)/\(Self.label)"])
        if bootstrapNow {
            _ = runLaunchctl(["bootout", "gui/\(uid)/\(Self.label)"])
            _ = runLaunchctl(["bootstrap", "gui/\(uid)", plistURL.path])
        }
        fputs("LaunchAgentManager: autostart enabled (\(plistURL.path))\n", stderr)
        return true
    }

    @discardableResult
    func removePlist() -> Bool {
        let uid = getuid()
        _ = runLaunchctl(["disable", "gui/\(uid)/\(Self.label)"])
        let fm = FileManager.default
        if fm.fileExists(atPath: plistURL.path) {
            do {
                try fm.removeItem(at: plistURL)
            } catch {
                fputs("LaunchAgentManager: failed to remove plist: \(error)\n", stderr)
                return false
            }
        }
        fputs("LaunchAgentManager: autostart disabled\n", stderr)
        return true
    }

    private func runLaunchctl(_ args: [String]) -> Int32 {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        proc.arguments = args
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus
        } catch {
            return -1
        }
    }
}
