# Windows Porting & DIY Development Guide / Windows 适配与自行开发指南

> **License**: MIT — You are warmly welcome to fork this repo, build a Windows version for personal use, publish a companion app, or submit a Pull Request!  
> **协议**：MIT 开源协议 — 非常欢迎 Windows 用户直接基于本仓库的底层协议、皮肤资产与源码逻辑，在 Windows 环境下自行开发或提 PR！

---

## 1. What Can Be Reused 100% Directly / 可 100% 直接复用的底层资产

The macOS app (`src/*.swift`) uses native `AppKit` / `CoreGraphics`, so `.swift` files cannot be compiled directly into a Windows `.exe`. However, **the most valuable and time-consuming assets are completely platform-agnostic and ready to use out of the box**:

macOS 端 `src/*.swift` 基于原生 `AppKit` / `CoreGraphics`，无法在 Windows 直接编译为 `.exe`；但**最核心、最耗时的资产全部与平台无关，可直接原封不动复用**：

| Asset / 资产 | Path / 路径 | Description / 说明 |
|---|---|---|
| **8 Original Articulated Skins** | `skins/01_christmas/` … `skins/08_steam_train/` | All shared-canvas layered PNGs (`sprite.png`, `tail.png`, `front_wing.png`, `abdomen.png`, `mount.png`, `wheel_*.png`, `goal.png`, etc.) + `skin.json` parameters (colors, anchors, swing degrees, bobbing, heights). |
| **Universal JSON Protocol** | `src/ProgressDataSource.swift` | Watches `~/.config/contextparade/progress.json` (on Windows: `%USERPROFILE%\.config\contextparade\progress.json`) with fields `progress` (`0.0–1.0` or `0–100`), `level` (`green`/`yellow`/`red`), `label`, `steps`, `tokens`. |
| **Traffic-Light Thresholds** | `src/ContextWatcher.swift` | Green `0%–66%`, Yellow `67%–99%` (`80k` tokens / `55` steps), Red `100%` (`120k` tokens / `85` steps) triggering the goal burst. |
| **Auto Holiday Schedule** | `src/SkinManager.swift` | Scheme B Gregorian + Chinese Lunar calendar schedule:<br>• `12/01–12/31`: `01_christmas`<br>• `01/01–02/28` (+ Lunar `1/1–1/17`): `02_spring_festival`<br>• `03/15–04/30`: `03_spring_sakura`<br>• Lunar `5/5` (`-5d` to `+2d`): `04_dragon_boat`<br>• `07/01–08/15`: `05_summer_dragonfly`<br>• Lunar `8/15` `-7d` to `10/07`: `06_mid_autumn`<br>• `10/25–11/15`: `07_autumn_witch`<br>• All other dates: `08_steam_train` |
| **Visual Layout Metrics** | `src/HudView.swift` & `src/Models.swift` | HUD height `82px`, track `y = 7px`, rail thickness `2.2px`, sprite height `34–40px` (default `37px`), pill badge & capsule colors. |
| **Animation Reference** | `src/GoalRenderer*.swift` | Exact math for wheel rotation, tail/wing/oar oscillation, trail particles, and 100% goal bursts—easy to port 1:1 to HTML5 Canvas 2D or SkiaSharp. |

---

## 2. What Needs to Be Built on Windows / Windows 端仅需实现的外壳模块

1. **Click-Through Transparent Overlay Window**：
   - Borderless, always-on-top, click-through (`WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST | WS_EX_TOOLWINDOW` so it stays out of `Alt+Tab` and taskbar).
   - Dock flush to the **WorkArea bottom edge** (right above the Windows taskbar) via `SPI_GETWORKAREA` with proper per-monitor DPI scaling (`125%` / `150%` / `200%`).
2. **System Tray + Global Hotkeys**：
   - Tray icon with skin switcher, auto-schedule toggle, pause/resume, and Launch at Startup (`HKCU\Software\Microsoft\Windows\CurrentVersion\Run`).
   - Hotkeys: `Ctrl+Alt+H` (Hide & Pause / 0% CPU), `Ctrl+Alt+P` (`0→100%` Demo), `Ctrl+Alt+S` (Next Skin).
3. **2D Renderer**：
   - Recommended stacks:
     - **Tauri v2 (Rust) + Vanilla HTML5 Canvas 2D** *(recommended: ~4 MB installer using built-in WebView2, 1:1 mapping from `CoreGraphics` to Canvas 2D)*, or
     - **C# (.NET 8) + WPF / SkiaSharp**, or
     - **Python + PySide6 / PyQt6** *(fastest for personal DIY)*.
4. **Data Source Watchers**：
   - Universal JSON file watcher (`%USERPROFILE%\.config\contextparade\progress.json`) + PowerShell bridge scripts (`claude_code_statusline.ps1` / `push_progress.ps1`).
   - Optional native Antigravity watcher targeting Windows user data directories (`%USERPROFILE%\.gemini\antigravity` and `%APPDATA%\Antigravity`).

---

## 3. One-Shot AI Coding Prompt for Windows DIY / 给 AI 编程工具的一键移植提示词

If you use **Antigravity, Claude Code, or Cursor** on Windows, clone this repo and paste the prompt below to bootstrap a working Windows version quickly:

如果你在 Windows 上使用 **Antigravity / Claude Code / Cursor**，克隆本仓库后直接把下面这段提示词发给 AI 即可快速启动移植：

```text
Read docs/WINDOWS_PORT_GUIDE.md, src/Models.swift, src/SkinManager.swift, src/ProgressDataSource.swift, and src/HudView.swift.
Build a lightweight native Windows 10/11 companion app in a new `windows/` folder using Tauri v2 (Rust) + vanilla HTML5 Canvas 2D (no Electron).
Requirements:
1. Reuse all 8 skins directly from `skins/` (parse `skin.json` and render shared-canvas layered PNGs with limb/tail/wing/wheel articulation).
2. Borderless, transparent, always-on-top, click-through overlay docked cleanly above the Windows taskbar (respecting WorkArea and DPI scaling).
3. Support traffic-light capsule colors (0-66% green, 67-99% yellow, 100% red + celebration particles), system tray menu, global hotkeys (Ctrl+Alt+H/P/S), Scheme B Gregorian/Lunar auto skin schedule, and watching `%USERPROFILE%\.config\contextparade\progress.json`.
4. Add PowerShell helper scripts for Claude Code statusLine and generic progress pushing.
```

---

## 4. Vote or Share Your Port / 投票与分享你的移植版

- Want an official Windows release? Add a 👍 on [Issue #1](https://github.com/goodgohain365/ContextParade/issues/1).
- Built a Windows port or want to submit a PR? Drop a comment on [Issue #1](https://github.com/goodgohain365/ContextParade/issues/1) so other Windows users can find and test it!
