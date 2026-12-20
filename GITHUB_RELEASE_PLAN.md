# ContextParade（原 ContextSledHUD）· macOS `.app` 化与 GitHub 开源发布计划

> 目标：在补齐全部 8 套季节/常驻皮肤后，将 **ContextParade**（原名 `ContextSledHUD`）打包为独立可分发的 macOS 原生菜单栏应用（`.app` / `.dmg`），并以干净、脱敏、合规的方式开源发布到 GitHub。

---

## 一、三阶段总里程碑

| 阶段 | 目标 | 核心交付物 | 当前状态 |
|---|---|---|---|
| **Phase 1：8 套皮肤全量补齐** | 完成全部 8 套原创统一画风皮肤（`01`–`08`）并接入方案 B 自动日期调度 | `skins/01`–`08` + 对应 `GoalRenderer*.swift` + 版权记录 `CREDITS.md` | ✅ 已完成（`8/8`） |
| **Phase 2：macOS `.app` 工程化** | 从单二进制 CLI 形态升级为标准 `.app` Bundle + `.dmg` 安装包 + 双语与通用数据源 | `ContextParade.app`（Universal Binary）、`Info.plist`、`.icns`、开机自启、`L10n`、`ProgressDataSource`、`dist/ContextParade-v1.0.0-universal.dmg` | ✅ 已完成并实机验收 |
| **Phase 3：GitHub 开源发布** | 隐私脱敏审计、文档与视觉素材完备，发布 `v1.0.0` Release | MIT `LICENSE`、中英双语 `README.md` / `README_CN.md`、8 套动效 GIF/视频、GitHub Release | 🟡 文档与审计就绪，待发 Release |

---

## 二、Phase 2：macOS `.app` 打包技术清单

### 1. 标准 App Bundle 结构
```text
ContextSledHUD.app/
└── Contents/
    ├── Info.plist                 # CFBundleIdentifier, LSUIElement=true(纯菜单栏), 版本号, 最低 macOS 13.0
    ├── MacOS/
    │   └── ContextSledHUD         # lipo 合并 arm64 + x86_64 Universal Binary
    └── Resources/
        ├── AppIcon.icns           # 应用图标（16~1024px iconset 生成）
        └── skins/                 # 内置 8 套官方皮肤（明文 JSON + 独立分层 PNG，无加密打包）
            ├── 01_christmas/
            ├── ...
            └── 08_steam_train/
```

### 2. 皮肤加载与全开放二创机制（「内置 + 用户覆写」+ 零编译热改）
为让后来者无需懂 Swift 或重编 App 也能自由优化、替换、二创动图与参数，App 化后全面开放以下能力：
1. **无 App Sandbox 沙盒限制**：不启用 `com.apple.security.app-sandbox`，确保 App 可自由读写用户自定义皮肤目录与外部脚本进度源；
2. **双路径合并加载 + 同 ID 覆写**：
   - **内置目录**：`Bundle.main.resourceURL?.appendingPathComponent("skins")`（内置 8 套，保持明文 `skin.json` + 透明分层 PNG，不加密、不打包为二进制图集）；
   - **用户自定义目录**：`~/Library/Application Support/ContextSledHUD/skins/`（**同 ID 自动覆盖内置皮肤**，新 ID 自动加入皮肤列表与 `⌃⌥S` 轮切）；
3. **菜单栏一键二创工作流**：
   - **「导出当前皮肤到自定义目录…」**：一键把当前内置皮肤的完整 `skin.json` 与全部分层 PNG 复制到用户目录并在 Finder 打开，改图/调参数即可直接生效；
   - **「打开自定义皮肤目录…」**：直达 `Application Support/ContextSledHUD/skins/`；
   - **「重载皮肤」**：零重启热重载改好的 PNG 与 `skin.json` 参数（`bobAmplitude`、`tiltDegrees`、`limbLayers` 枢轴/角度/相位、颜色、终点图尺寸等全量 JSON 驱动）；
4. **开放式文档与许可**：
   - 代码采用 **MIT License**，8 套原创皮肤素材采用同样宽松的 **MIT / CC0** 许可（允许自由二创、改图、再分发）；
   - 仓库附带 `SKIN_AUTHORING.md`（全字段说明 + 分层抠图与枢轴规范）与 `skins/_template/` 模板，以及一键编译脚本 `build.sh` / `scripts/package_app.sh`，方便进阶开发者自由增改 `GoalRenderer*.swift` 特效。

### 3. 权限引导、开机自启与分发体验
- **窗口追踪与权限提示**：`CGWindowListCopyWindowInfo` 获取目标窗口位置（如需读取窗口标题则补充 Screen Recording 提示，或保持纯 `ownerName` 零权限追踪）；首次启动若未检测到目标窗口，菜单栏显示清晰状态提示而非静默无响应。
- **开机自启开关**：菜单栏增加「登录时启动（Launch at Login）」，macOS 13+ 优先采用原生 `SMAppService.mainApp`，零外部 plist 维护成本。
- **签名与公证说明**：
  - 本地自用 / 开源初始版支持 ad-hoc 签名（`codesign --force --deep --sign -`），在 README 注明首次打开右键「打开」或 `xattr -cr` 说明；
  - 若后续接入 Apple Developer ID，可直接无缝对接 `notarytool` 公证。
- **一键打包脚本**：新增 `scripts/package_app.sh` 与 `scripts/make_dmg.sh`，一键生成 `dist/ContextSledHUD.app` 与 `dist/ContextSledHUD-v1.0.0-universal.dmg`（带 Applications 快捷拖拽背景）。

### 4. 数据源解耦（提升 GitHub 社区通用价值）
为避免只绑定单一客户端，在 `ContextWatcher.swift` 层抽离协议 `ProgressDataSource`：
- **默认内置源**：`AntigravityContextSource`（读取 `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl`，对齐步数 / Token / 文件大小三阈值）；
- **预留通用扩展源**（v1.0 可作为配置开关或 v1.1 路线图）：
  - `FileWatchProgressSource`：监听任意 JSON 文件（`{"progress": 0.65, "level": "green", "label": "..."}`），方便任意 AI 工具（Claude Code / Cursor / 自定义脚本）用 3 行脚本接入悬浮动画；
  - 可配置目标挂载窗口名称（默认 `Antigravity`，允许用户在设置中切换或自由悬浮桌面）。

---

## 三、Phase 3：GitHub 开源发布前合规与脱敏检查清单

发布前必须逐项打勾验证：

- [x] **零硬编码路径审计**：`grep -rn "/Users/" src/ scripts/ skins/` 返回为空；
- [x] **零个人隐私审计**：仓库内不含任何个人会话 ID、交易/持仓记录、日志文本、私有目录名或个人配置；
- [x] **素材版权清点**：每套皮肤（`01`–`08`）均在 [`CREDITS.md`](./CREDITS.md) 明确标明来源与许可（全部原创自有 / MIT），严禁不明版权或带水印素材；
- [x] **构建产物清理**：确认 `.gitignore` 生效，Git 历史中不提交 `bin/`、`build/`、`dist/`、`.dmg`、`HANDOFF.md` 或临时调试图；
- [x] **开源基础文件齐备**：
  - `LICENSE`（MIT）；
  - `README.md`（英文主文档）+ `README_CN.md`（中文文档），含 8 套皮肤展示表、快捷键表、通用 JSON 源接入示例、自定义皮肤教程；
- [x] 录制 8 套皮肤高清动效 GIF 与总览图（`docs/demos/`）并嵌入双语 README；
- [ ] 初始化 Git 仓库并发布 GitHub `v1.0.0` Release（附 Universal `.dmg` 与 SHA256 校验值）。
