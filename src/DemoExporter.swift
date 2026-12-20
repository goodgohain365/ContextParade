import AppKit
import CoreGraphics
import Foundation

/// 离屏演示帧导出器（--export-demos <dir>）：
/// 直接复用 HudView 真实 CoreGraphics 渲染，零屏幕录制权限、零隐私泄露，批量导出 8 套皮肤 PNG 帧序列。
enum DemoExporter {
    struct SkinMeta: Codable {
        let id: String
        let name: String
        let nameEn: String
    }

    static func run(outputDir: String) {
        L10n.preference = .en
        let fm = FileManager.default
        let outRoot = URL(fileURLWithPath: (outputDir as NSString).expandingTildeInPath, isDirectory: true)
        try? fm.createDirectory(at: outRoot, withIntermediateDirectories: true)

        let manager = SkinManager()
        let skins = manager.installedSkins
        guard !skins.isEmpty else {
            fputs("DemoExporter: no skins found.\n", stderr)
            return
        }

        let width: CGFloat = 480.0
        let height: CGFloat = 82.0
        let scale: CGFloat = 2.0
        let pxW = Int(width * scale)
        let pxH = Int(height * scale)

        let fps: CGFloat = 16.0
        let dt: CGFloat = 1.0 / fps
        let runFrames = 30        // 0.06 -> 1.00 (~1.88s)
        let celebrateFrames = 18  // 100% 满格爆发 (~1.12s)
        let totalFrames = runFrames + celebrateFrames

        var metas: [SkinMeta] = []

        for loaded in skins {
            let skinId = loaded.config.id
            let skinDir = outRoot.appendingPathComponent(skinId, isDirectory: true)
            try? fm.createDirectory(at: skinDir, withIntermediateDirectories: true)

            metas.append(SkinMeta(
                id: skinId,
                name: loaded.config.name,
                nameEn: loaded.config.nameEn ?? loaded.config.name
            ))

            let view = HudView(
                frame: NSRect(x: 0, y: 0, width: width, height: height),
                skin: loaded.config,
                sprite: loaded.sprite,
                goalSprite: loaded.goalSprite,
                tailSprite: loaded.tailSprite,
                frontWingSprite: loaded.frontWingSprite,
                abdomenSprite: loaded.abdomenSprite,
                mountSprite: loaded.mountSprite,
                limbSprites: loaded.limbSprites,
                skinDirectory: loaded.directory
            )
            view.isDemoMode = true

            // 先热身 2 帧让内部动画相位初始化平稳
            var phase: CGFloat = 0.0
            for i in 0..<totalFrames {
                autoreleasepool {
                    if i < runFrames {
                        let t = CGFloat(i) / CGFloat(max(runFrames - 1, 1))
                        // 轻微 ease-in-out 让起步与抵达更自然
                        let eased = t * t * (3.0 - 2.0 * t)
                        let p = 0.06 + 0.94 * eased
                        view.displayProgress = p
                        view.level = p >= 1.0 ? .red : (p >= 0.67 ? .yellow : .green)
                        view.celebrationTime = (p >= 1.0) ? 0.01 : 0.0
                    } else {
                        view.displayProgress = 1.0
                        view.level = .red
                        view.celebrationTime = CGFloat(i - runFrames + 1) * dt
                    }
                    phase += dt
                    view.phaseTime = phase

                    guard let rep = NSBitmapImageRep(
                        bitmapDataPlanes: nil,
                        pixelsWide: pxW,
                        pixelsHigh: pxH,
                        bitsPerSample: 8,
                        samplesPerPixel: 4,
                        hasAlpha: true,
                        isPlanar: false,
                        colorSpaceName: .deviceRGB,
                        bytesPerRow: 0,
                        bitsPerPixel: 0
                    ) else { return }
                    rep.size = NSSize(width: width, height: height)

                    NSGraphicsContext.saveGraphicsState()
                    if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
                        NSGraphicsContext.current = ctx
                        ctx.cgContext.clear(CGRect(x: 0, y: 0, width: width, height: height))
                        view.draw(view.bounds)
                        ctx.flushGraphics()
                    }
                    NSGraphicsContext.restoreGraphicsState()

                    if let png = rep.representation(using: .png, properties: [:]) {
                        let fileURL = skinDir.appendingPathComponent(String(format: "frame_%03d.png", i))
                        try? png.write(to: fileURL)
                    }
                }
            }
            fputs("DemoExporter: exported \(totalFrames) frames for \(skinId)\n", stderr)
        }

        if let data = try? JSONEncoder().encode(metas) {
            try? data.write(to: outRoot.appendingPathComponent("manifest.json"))
        }
        fputs("DemoExporter: done -> \(outRoot.path)\n", stderr)
    }
}
