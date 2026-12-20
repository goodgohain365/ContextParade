# ContextParade

[English](README.md) · [简体中文](README_CN.md)

A lightweight, native macOS menu-bar transparent floating progress HUD powered by Swift, AppKit, and CoreGraphics. Watch original animated characters—from Santa's reindeer sled to a retro rainbow steam train—run across a razor-thin progress rail as your AI coding context fills up, celebrating at 100% with custom particle bursts.

<p align="center">
  <img src="docs/demos/all_skins_parade.gif" alt="ContextParade 8 Built-in Animated Skins" width="860" />
</p>

- **Native & Zero-Token**: Pure Swift / CoreGraphics (`arm64` + `x86_64` Universal Binary), click-through overlay, 0 tokens consumed at runtime, and 0% CPU when paused.
- **8 Original Animated Skins**: Multi-layer articulated animations (wagging tails, flapping wings, spinning wheels, paddling oars) with **Scheme B** automatic Gregorian & Chinese lunar calendar scheduling.
- **Universal Data Sources**: Built-in live watcher for Antigravity sessions **plus** a universal JSON file source so Claude Code, Cursor, Codex, or any custom script can drive the HUD in 3 lines.
- **Bilingual UI (EN / 简体中文)**: Hot-switchable from the menu bar (or `--lang en|zh`) with zero restart.
- **Open & Moddable**: Plaintext `skin.json` + transparent PNG layers, one-click skin export, user override directory, and live hot-reload without recompiling.

---

## 8 Built-in Skins (Scheme B Auto-Schedule)

In **Auto by Date (Scheme B)** mode, ContextParade automatically switches to 7 seasonal/festival themes during their calendar windows and defaults to **Retro Rainbow Steam Train** for all other days. You can lock any skin manually from the menu bar or cycle anytime with `⌃⌥S`.

| # | Skin ID | Auto Window (Scheme B) | Runner & Articulated Motion | Goal & 100% Burst |
|---|---|---|---|---|
| 01 | `01_christmas` | Dec 1 – Dec 31 | Santa & Rudolph sled (4 animated reindeer legs, bobbing hat pom, glowing red nose, snow tracks & spray) | Christmas tree + multicolor fireworks & gifts |
| 02 | `02_spring_festival` | Jan 1 – Feb 28 (through Lantern Festival) | Wealth God riding Koi (articulated tail wag + dual-layer rolling turquoise waves) | Treasure bowl + red-gold firecrackers & coins |
| 03 | `03_spring_sakura` | Mar 15 – Apr 30 | Cat cycling after cherry blossoms (flowing scarf + rolling spoked wheels) | Sakura tree + falling cherry blossom shower |
| 04 | `04_dragon_boat` | Lunar Dragon Boat −5d to +2d | Dragon boat crew (3 synchronized paddling oars + rolling waves) | Chinese red drum & zongzi + drum-wave fireworks |
| 05 | `05_summer_dragonfly` | Jul 1 – Aug 15 | Turquoise glass dragonfly (4-layer dual-wing flap + periodic tail water-tap ripples) | 3-tier swaying lotus cluster + petals & fireflies |
| 06 | `06_mid_autumn` | Lunar Mid-Autumn −7d to Oct 7 | Jade Rabbit on auspicious clouds (flowing laurel-gold ribbons + glowing cloud mist) | Full moon & osmanthus branch + golden petals |
| 07 | `07_autumn_witch` | Oct 25 – Nov 15 | Broomstick witch & bristling cat (synced broom brush, cape & cat tail) | Bubbling cauldron with pumpkins & tumbling skeleton |
| 08 | `08_steam_train` | **Default on all other days** | Retro rainbow steam train (5 true-speed spoked wheels, piston rods, rainbow steam puffs) | Vintage railway station & 3-color signal light |

All artwork is 100% original to this project; see [`CREDITS.md`](CREDITS.md) for asset details.

<details>
<summary><strong>Click to view individual HD GIF demos for all 8 skins</strong></summary>

| 01 · Santa & Reindeer Sled | 02 · Wealth God & Koi |
| :---: | :---: |
| ![01_christmas](docs/demos/01_christmas.gif) | ![02_spring_festival](docs/demos/02_spring_festival.gif) |

| 03 · Sakura Cycling Cat | 04 · Dragon Boat |
| :---: | :---: |
| ![03_spring_sakura](docs/demos/03_spring_sakura.gif) | ![04_dragon_boat](docs/demos/04_dragon_boat.gif) |

| 05 · Azure Glass Dragonfly | 06 · Moon Rabbit on Clouds |
| :---: | :---: |
| ![05_summer_dragonfly](docs/demos/05_summer_dragonfly.gif) | ![06_mid_autumn](docs/demos/06_mid_autumn.gif) |

| 07 · Broomstick Witch | 08 · Retro Rainbow Train |
| :---: | :---: |
| ![07_autumn_witch](docs/demos/07_autumn_witch.gif) | ![08_steam_train](docs/demos/08_steam_train.gif) |

</details>

---

## Installation

### Requirements
- **macOS 13.0 (Ventura) or later** (Apple Silicon & Intel Universal Binary)
- *Want a Windows version?* Vote with 👍 on [Issue #1](https://github.com/goodgohain365/ContextParade/issues/1).

### Option 1: Download `.dmg` (Recommended)
1. Download `ContextParade-v1.0.0-universal.dmg` from the [GitHub Releases](../../releases) page.
2. Open the `.dmg` and drag **ContextParade.app** into `/Applications`.
3. Launch **ContextParade** from Applications (it lives quietly in the top menu bar).

> **First-Launch Note (Ad-hoc Signed Build)**  
> Open-source builds are ad-hoc signed rather than Apple-notarized. If macOS Gatekeeper warns that the app is from an unidentified developer, either:
> - **Right-click** `ContextParade.app` → **Open** → confirm **Open**, or
> - Run once in Terminal:
>   ```bash
>   xattr -cr /Applications/ContextParade.app
>   ```

### Option 2: Build from Source
Requires Xcode Command Line Tools (`xcode-select --install`).

```bash
# Build Universal .app bundle (arm64 + x86_64) → dist/ContextParade.app
bash build_app.sh

# Build distributable .dmg + .sha256 → dist/ContextParade-v1.0.0-universal.dmg
bash build_dmg.sh

# Or quick local binary build → bin/ContextParade
bash build.sh
```

---

## Global Hotkeys

| Shortcut | Action |
|---|---|
| `⌃⌥H` (`Control + Option + H`) | Hide & pause (0.2s fade-out, stops rendering & polling, 0% CPU) / Resume |
| `⌃⌥P` (`Control + Option + P`) | Play a full `0% → 100%` demo parade including the 100% goal burst |
| `⌃⌥S` (`Control + Option + S`) | Cycle to the next installed skin |

From the menu bar icon you can also toggle **Auto by Date (Scheme B)**, **Free-Floating Mode** (drag anywhere on screen), **Launch at Login**, **Language (System / English / 简体中文)**, and **Data Source**.

---

## Universal JSON Data Source (Claude Code / Cursor / Any Script)

Switch **Data Source → JSON File** in the menu bar to drive ContextParade from **any** tool, agent, or script. It watches `~/.config/contextparade/progress.json` (override with `CONTEXTPARADE_PROGRESS_FILE`) using lightweight `mtime` polling.

### 1. Claude Code (Native `statusLine` Bridge — 5 Lines)

Copy [`examples/claude_code_statusline.sh`](examples/claude_code_statusline.sh) to `~/.config/contextparade/` (make it executable with `chmod +x`), then add 5 lines to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.config/contextparade/claude_code_statusline.sh"
  }
}
```

It reads Claude Code's live `context_window.used_percentage` via `stdin`, atomically updates `progress.json`, and requires zero third-party dependencies (macOS built-in `python3`).

### 2. Cursor, Codex, or Any Custom Script

Use [`examples/push_progress.sh`](examples/push_progress.sh) from any hook, CLI wrapper, or timer:

```bash
./examples/push_progress.sh 72 "Cursor · 72%"
```

Or write the JSON file directly in 3 lines:

```bash
mkdir -p ~/.config/contextparade
cat > ~/.config/contextparade/progress.json <<'EOF'
{"progress": 0.72, "level": "yellow", "label": "Cursor · 72%"}
EOF
```

### Supported JSON Fields
| Field | Type | Description |
|---|---|---|
| `progress` | `number` | `0.0–1.0` (values `> 1` are treated as `0–100` percentage) |
| `level` | `string` *(optional)* | `"green"`, `"yellow"`, or `"red"` (auto-derived if omitted: `<0.67` green, `<1.0` yellow, `1.0` red) |
| `label` | `string` *(optional)* | Status text shown in the menu bar |
| `steps` | `int` *(optional)* | Step counter displayed in menu status |
| `tokens` | `int` *(optional)* | Token count displayed in menu status |

---

## Custom Skins & Modding (Zero-Compile)

ContextParade loads built-in skins from `ContextParade.app/Contents/Resources/skins/` and merges them with user skins from:

```text
~/Library/Application Support/ContextParade/skins/
```

- **Same-ID Override**: A folder with an existing ID (e.g. `01_christmas`) overrides the built-in skin.
- **Add New Skins**: Any new folder containing a valid `skin.json` and PNG assets automatically joins the menu and `⌃⌥S` cycle.
- **Fast Workflow**:
  1. Click **Menu Bar → Export Current Skin to Custom Folder…** to copy a full skin template into `Application Support`.
  2. Edit `skin.json` (colors, `spriteHeight`, `bobAmplitude`, `tailSwingDegrees`, `limbLayers`, etc.) or swap PNG layers.
  3. Click **Menu Bar → Reload Skins** to see changes immediately without restarting.

---

## Windows Support & DIY Porting

ContextParade currently ships as a native macOS 13+ app. Because the project is **MIT-licensed** and all 8 layered skins (`skins/`), `skin.json` schemas, traffic-light thresholds, holiday schedules, and the universal `progress.json` protocol are 100% platform-agnostic, **Windows users and developers are welcome to build their own Windows version directly on top of this repo** (or submit a PR).

- Read the complete porting spec & ready-to-use AI coding prompt: [`docs/WINDOWS_PORT_GUIDE.md`](docs/WINDOWS_PORT_GUIDE.md)
- Vote 👍 for an official Windows build or share your community port: [Issue #1](https://github.com/goodgohain365/ContextParade/issues/1)

---

## License & Credits

- Code and original skin assets are licensed under the [MIT License](LICENSE).
- Full per-skin artwork provenance is documented in [`CREDITS.md`](CREDITS.md).
