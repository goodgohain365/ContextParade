# ContextParade v1.0.0 — Initial Public Release

A lightweight, native macOS menu-bar transparent floating progress HUD powered by Swift, AppKit, and CoreGraphics. Watch 8 original animated characters—from Santa's reindeer sled to a retro rainbow steam train—parade across a razor-thin progress rail as your AI coding context fills up, celebrating at 100% with custom particle bursts.

> **简体中文摘要**：ContextParade 首个开源正式版！纯 Swift / CoreGraphics 原生构建（Apple Silicon + Intel 通用二进制），鼠标穿透、运行期 0 Token 消耗、暂停 0% CPU；内置 8 套原创多层摆动皮肤与公历/农历自动节日换肤（方案 B），支持 Antigravity 实时监听与通用 JSON 文件数据源（3 行代码接入 Claude Code / Cursor / Codex）。

---

## Highlights

- **Native & Zero-Token**: Universal Binary (`arm64` + `x86_64`) for macOS 13.0+, click-through overlay, 0 tokens consumed at runtime, 0% CPU when paused (`⌃⌥H`).
- **8 Original Animated Skins**: Multi-layer articulated motion (wagging tails, flapping wings, spinning spoked wheels, paddling oars, galloping legs) + **Scheme B** automatic Gregorian & Chinese lunar calendar switching (`01_christmas` → `08_steam_train`).
- **Dual Data Sources**: Built-in live Antigravity context watcher + universal JSON file watcher (`~/.config/contextparade/progress.json`) for Claude Code, Cursor, Codex, or any custom script.
- **Bilingual UI**: Hot-switchable **System / English / 简体中文** from the menu bar (or `--lang en|zh`).
- **Zero-Compile Modding**: Export any built-in skin to `~/Library/Application Support/ContextParade/skins/`, edit `skin.json` or PNG layers, and hot-reload without restarting.

---

## Downloads & Checksums

| File | Architecture | SHA-256 |
|---|---|---|
| `ContextParade-v1.0.0-universal.dmg` | Apple Silicon (`arm64`) + Intel (`x86_64`) | `1d02634c89c4304be0427ead2521960e96a3c1d936c8f99fd12bfddd786219fe` |

### First-Launch Note (Ad-hoc Signed)
This open-source build is ad-hoc signed (not Apple-notarized). If macOS Gatekeeper warns about an unidentified developer:
- **Right-click** `ContextParade.app` → **Open** → confirm **Open**, or
- Run once in Terminal:
  ```bash
  xattr -cr /Applications/ContextParade.app
  ```
