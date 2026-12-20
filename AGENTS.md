# ContextParade（原 ContextSledHUD）项目开发规范（Workspace Agents Rules）

> 本文件位于项目根目录，任何在本项目打开的新会话都会自动加载。  
> 完整制作 SOP 见全局技能 `context-sled-hud-skins`；对外文档见 [`README.md`](./README.md) / [`README_CN.md`](./README_CN.md)。

## 1. 项目定位与核心目标

- **产品**：macOS 原生轻量菜单栏透明悬浮进度条（Swift / AppKit / CoreGraphics，鼠标穿透，运行期 0 Token 消耗，品牌名 **ContextParade**）。
- **阶段目标**：
  1. **Phase 1（已完成，8/8 ✅）**：已补齐全部 8 套皮肤（`01_christmas`、`02_spring_festival`、`03_spring_sakura`、`04_dragon_boat`、`05_summer_dragonfly`、`06_mid_autumn`、`07_autumn_witch`、`08_steam_train`）。
  2. **Phase 2（已完成 ✅）**：已打包独立 macOS `ContextParade.app`（Universal Binary `arm64 + x86_64`、`resources/AppIcon.icns`、内置+用户双皮肤目录、通用 JSON 源、中英双语 UI、开机自启与 `dist/ContextParade-v1.0.0-universal.dmg`）。
  3. **Phase 3（GitHub 开源准备就绪）**：已完成脱敏审计、[`CREDITS.md`](./CREDITS.md)、MIT [`LICENSE`](./LICENSE)、中英双语 `README`，待录制动效 GIF/视频并发布 GitHub `v1.0.0` Release。

## 2. 开发与防卡死硬红线

1. **单会话只做 1 套皮肤**：每套新皮肤完成后立即编译验收并更新台账，不在同一长会话连续堆叠多套皮肤。
2. **分文件隔离，禁止单次输出超长整文件**：
   - 底座代码保留在 `src/Models.swift`、`ContextWatcher.swift`、`HudView.swift`、`GlobalHotKey.swift`、`AppDelegate.swift`、`SkinManager.swift`、`GoalRenderer.swift`、`GoalRendererChristmas.swift`、`GoalRendererSpring.swift`、`GoalRendererSakura.swift`、`GoalRendererDragonBoat.swift`、`GoalRendererDragonfly.swift`、`GoalRendererMidAutumn.swift`、`GoalRendererWitch.swift`、`GoalRendererTrain.swift`。
   - 每新增 1 套皮肤，只新建独立 `src/GoalRenderer<Theme>.swift` 与 `skins/<id>/` 资源目录（单文件改动控制在 `100–200` 行内）。
3. **素材与版权红线**：
   - 严禁用纯代码几何硬画粗糙主角；优先免版权透明插画（CC0 / 开源许可），中文创意组合网搜无合适图时先征得用户同意再生成原创底图精抠。
   - **禁止混入不明版权或带水印素材**；每套皮肤须在 `CREDITS.md` 登记素材来源与许可。
   - 下载/精抠后的贴图必须用 `read_file` 实看验收（深浅底无白边、镂空孔干净、从左向右奔跑）。
   - 双层局部摆动皮肤（`body.png` + `tail.png`）必须**同尺寸共享画布**并在连接处预留隐藏重叠舌。
   - **主题色调协调统一铁律**：进度条 `railColors`、端头柔光、贴地交互底效（如雪道/雪粉、水波/浪花、路面风线等）必须与场景介质色调高度统一（如雪橇配淡冰蓝→霜白雪道、锦鲤/龙舟配碧青水蓝，而非与水面/雪地割裂的冲突色），并同步验收深/浅双底清晰度。
4. **开源脱敏红线**：
   - `src/`、脚本与公开文档中**严禁**硬编码本机用户名路径（`/Users/...`）、个人会话 ID、私密工作区名或任何个人业务信息。
   - 所有运行时路径统一使用 `FileManager.default.homeDirectoryForCurrentUser` / `Bundle.main` / `Application Support`。

## 3. 黄金参数与快捷验证命令

- **核心比例**：`hudHeight = 82.0`、`trackY = 7.0`、`trackH = 2.2`、`spriteHeight = 34–40`（基准 `37`）。
- **全局快捷键**：`⌃⌥H` 隐藏暂停 / 恢复、`⌃⌥P` 演示 `0→100%`、`⌃⌥S` 轮切皮肤。
- **编译并重启本地 `.app` 运行**：
  ```bash
  bash build_app.sh \
    && (pkill -x ContextParade 2>/dev/null || true) \
    && open dist/ContextParade.app --args --live
  ```
- **打包 `.dmg`**：`bash build_dmg.sh`（加 `--rebuild` 自动先重编 `.app`）。
- **每次上线新皮肤必做**：同步更新 [`SKINS_ROADMAP.md`](./SKINS_ROADMAP.md)、[`CREDITS.md`](./CREDITS.md) 以及全局技能 `SKILL.md` 对应状态为 `✅ 已上线`。
