# ContextParade

[English](README.md) · [简体中文](README_CN.md)

一款轻量级 macOS 原生菜单栏透明悬浮上下文进度条（Swift / AppKit / CoreGraphics，鼠标穿透，运行期 0 Token 消耗）。随着 AI 对话上下文推进，8 套原创动画主角（从圣诞老人驯鹿雪橇到复古彩虹小火车）将在极细彩色轨道上奔跑前行，抵达 100% 时触发专属满格粒子/烟花特效。

<p align="center">
  <img src="docs/demos/all_skins_parade.gif" alt="ContextParade 8 套内置原创动态皮肤总览" width="860" />
</p>

- **原生轻量、零 Token**：纯 Swift / CoreGraphics 构建（`arm64` + `x86_64` 通用二进制），鼠标完全穿透不遮挡操作，一键暂停后 0% CPU 占用。
- **8 套原创动态皮肤**：支持多层独立摆动（摆尾、扇翅、滚轮、划桨、四蹄奔腾）与 **方案 B** 公历/农历自动节日调度。
- **双数据源解耦**：内置 Antigravity 实时上下文监听，同时支持**通用 JSON 文件源**——Claude Code、Cursor、Codex 或任意自定义脚本 3 行代码即可接入。
- **中英双语 UI**：菜单栏一键热切「跟随系统 / 简体中文 / English」（或启动参数 `--lang zh|en`），无需重启。
- **全开放零编译二创**：内置皮肤全部为明文 `skin.json` + 透明分层 PNG，支持一键导出到用户目录、同 ID 覆盖与零重启热重载。

---

## 8 套内置皮肤（方案 B 自动调度）

在 **自动按日期切换（方案 B）** 模式下，应用会在 7 个节日/季节窗口自动切换对应主题，**其余所有淡季空白日期默认常驻「复古彩虹小火车」**。也可在菜单栏手动锁定任意皮肤，或随时按 `⌃⌥S` 轮切。

| 序号 | 皮肤 ID | 自动窗口（方案 B） | 主角与分层动效 | 终点摆件 & 100% 满格特效 |
|---|---|---|---|---|
| 01 | `01_christmas` | `12/01 – 12/31` | 圣诞老人与红鼻子驯鹿雪橇（四蹄独立奔腾、帽尾摆动、鲁道夫红鼻光晕、雪毯双轨与飞雪） | 圣诞树 + 彩色烟花与礼盒爆发 |
| 02 | `02_spring_festival` | `01/01 – 02/28`（至正月十七） | 财神骑锦鲤（独立摆尾 + 锦鲤底双层滚动碧白浪花） | 聚宝盆 + 春节红金烟花与元宝铜钱喷涌 |
| 03 | `03_spring_sakura` | `03/15 – 04/30` | 骑单车追樱花的小猫（围巾随风飘动 + 前后双轮顺时针滚转） | 樱花树 + 漫天樱花雨 |
| 04 | `04_dragon_boat` | 农历端午节前 5 天 – 后 2 天 | 赛龙舟（龙头小舟、前景三桨同步划水 + 船底滚动浪花） | 立式中国红大鼓与双香粽 + 擂鼓声波环与水花烟花 |
| 05 | `05_summer_dragonfly` | `07/01 – 08/15` | 蓝绿琉璃蜻蜓（4 层共享画布双薄纱翅扑扇 + 独立长尾周期点水涟漪） | 三阶梯随风轻摇荷花丛 + 荷塘星爆与萤火虫群舞 |
| 06 | `06_mid_autumn` | 农历中秋前 7 天 – `10/07` | 玉兔踏祥云奔月（月桂金双飘带独立摆动 + 祥云月华流光） | 云端满月与桂花枝 + 星月礼花与金桂雨 |
| 07 | `07_autumn_witch` | `10/25 – 11/15` | 骑扫帚的小女巫与炸毛小猫（扫把尾/紫金披风/小猫尾同频摆动） | 沸腾大捣药罐（翻滚南瓜灯与三幕骷髅骨架）+ 魔法星爆 |
| 08 | `08_steam_train` | **其余所有日期默认常驻** | 复古彩虹小火车（5 轮等线速滚转辐条 + 双驱动曲柄活塞 + 彩虹蒸汽云） | 复古铁路站台与三色信号灯 + 彩虹蒸汽烟圈礼花 |

全部 8 套皮肤素材均为本项目原创自有，详见 [`CREDITS.md`](CREDITS.md)。

<details>
<summary><strong>点击展开查看 8 套皮肤高清独立动效 GIF</strong></summary>

| 01 · 圣诞老人驯鹿雪橇 | 02 · 财神骑锦鲤 |
| :---: | :---: |
| ![01_christmas](docs/demos/01_christmas.gif) | ![02_spring_festival](docs/demos/02_spring_festival.gif) |

| 03 · 樱花单车小猫 | 04 · 赛龙舟 |
| :---: | :---: |
| ![03_spring_sakura](docs/demos/03_spring_sakura.gif) | ![04_dragon_boat](docs/demos/04_dragon_boat.gif) |

| 05 · 蓝绿琉璃蜻蜓 | 06 · 玉兔踏祥云奔月 |
| :---: | :---: |
| ![05_summer_dragonfly](docs/demos/05_summer_dragonfly.gif) | ![06_mid_autumn](docs/demos/06_mid_autumn.gif) |

| 07 · 骑扫帚的小女巫 | 08 · 复古彩虹小火车 |
| :---: | :---: |
| ![07_autumn_witch](docs/demos/07_autumn_witch.gif) | ![08_steam_train](docs/demos/08_steam_train.gif) |

</details>

---

## 安装与运行

### 系统要求
- **macOS 13.0 (Ventura) 及以上**（支持 Apple Silicon 与 Intel 通用架构）
- *希望支持 Windows 版？* 欢迎前往 [Issue #1](https://github.com/goodgohain365/ContextParade/issues/1) 点 👍 投票。

### 方式一：下载 `.dmg` 安装包（推荐）
1. 前往 [GitHub Releases](../../releases) 下载 `ContextParade-v1.0.0-universal.dmg`。
2. 双击打开 `.dmg`，将 **ContextParade.app** 拖入 `/Applications`（应用程序）目录。
3. 打开 **ContextParade**，图标将静默驻留在顶部菜单栏。

> **首次打开提示（Ad-hoc 本地签名说明）**  
> 开源初始版采用 ad-hoc 签名（未经过 Apple 公证）。若 macOS 提示“无法验证开发者”，请任选以下一种方式放行：
> - 在「应用程序」中**右键点击** `ContextParade.app` → 选择**打开** → 再次确认**打开**；或
> - 在终端执行一次去隔离属性命令：
>   ```bash
>   xattr -cr /Applications/ContextParade.app
>   ```

### 方式二：从源码编译打包
需要安装 Xcode Command Line Tools（`xcode-select --install`）。

```bash
# 编译 Universal Binary .app（arm64 + x86_64）→ dist/ContextParade.app
bash build_app.sh

# 打包可分发 .dmg 与 .sha256 校验文件 → dist/ContextParade-v1.0.0-universal.dmg
bash build_dmg.sh

# 或快速编译本地单二进制 → bin/ContextParade
bash build.sh
```

---

## 全局快捷键

| 快捷键 | 功能说明 |
|---|---|
| `⌃⌥H`（`Control + Option + H`） | 一键收起并暂停（0.2s 淡出，停止渲染与轮询，0% CPU 占用）/ 再按恢复 |
| `⌃⌥P`（`Control + Option + P`） | 播放一遍 `0% → 100%` 完整演示动画（含终点满格特效） |
| `⌃⌥S`（`Control + Option + S`） | 一键轮切下一套已安装皮肤 |

通过顶部菜单栏图标还可随时切换：**自动按日期切换（方案 B）**、**自由悬浮模式**（可拖拽至屏幕任意位置并记住坐标）、**登录时启动**、**界面语言（跟随系统 / 简体中文 / English）** 与 **数据源**。

---

## 通用 JSON 数据源（Claude Code / Cursor / 任意脚本即接即用）

在菜单栏将 **数据源** 切换为 **JSON 文件**，即可让 Claude Code、Cursor、Codex 或任意本地脚本驱动悬浮进度条。应用默认通过轻量 `mtime` 轮询监听 `~/.config/contextparade/progress.json`（可通过环境变量 `CONTEXTPARADE_PROGRESS_FILE` 自定义路径）。

### 1. Claude Code（原生 `statusLine` 实时桥接 · 5 行配置）

将 [`examples/claude_code_statusline.sh`](examples/claude_code_statusline.sh) 复制到 `~/.config/contextparade/` 并赋予执行权限（`chmod +x`），在 `~/.claude/settings.json` 中加入以下 5 行即可实时联动：

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.config/contextparade/claude_code_statusline.sh"
  }
}
```

脚本直接读取 Claude Code 传入的 `context_window.used_percentage` 并原子写入 `progress.json`，仅依赖 macOS 自带 `python3`，无需安装额外工具。

### 2. Cursor、Codex 或任意自定义脚本

使用 [`examples/push_progress.sh`](examples/push_progress.sh) 在任意 Hook、终端脚本或定时任务中一行推送进度：

```bash
./examples/push_progress.sh 72 "Cursor · 72%"
```

或直接 3 行写入 JSON 文件：

```bash
mkdir -p ~/.config/contextparade
cat > ~/.config/contextparade/progress.json <<'EOF'
{"progress": 0.72, "level": "yellow", "label": "Cursor · 72%"}
EOF
```

### 支持的 JSON 字段
| 字段 | 类型 | 说明 |
|---|---|---|
| `progress` | `number` | 进度值 `0.0–1.0`（若大于 `1` 则自动按 `0–100` 百分比解析） |
| `level` | `string` *(可选)* | `"green"` / `"yellow"` / `"red"`（省略时按进度自动推导：`<0.67` 绿、`<1.0` 黄、`1.0` 红） |
| `label` | `string` *(可选)* | 菜单栏状态行显示的自定义标题 |
| `steps` | `int` *(可选)* | 可选步数显示 |
| `tokens` | `int` *(可选)* | 可选 Token 数显示 |

---

## 自定义皮肤与零编译二创

ContextParade 启动时会合并加载内置皮肤（`ContextParade.app/Contents/Resources/skins/`）与用户自定义皮肤目录：

```text
~/Library/Application Support/ContextParade/skins/
```

- **同 ID 覆盖**：用户目录中与内置同名的文件夹（如 `01_christmas`）会自动覆盖内置皮肤。
- **新增皮肤**：放入包含合法 `skin.json` 与透明 PNG 的新文件夹，即可自动出现在菜单栏与 `⌃⌥S` 轮切队列中。
- **最快二创流程**：
  1. 点击菜单栏 **导出当前皮肤到自定义目录…**，一键复制完整 `skin.json` 与分层 PNG 并打开 Finder；
  2. 修改贴图或调整 `skin.json` 参数（配色、`spriteHeight`、`bobAmplitude`、`tailSwingDegrees`、`limbLayers` 等）；
  3. 点击菜单栏 **重载皮肤**，无需重启即可实时生效。

---

## Windows 适配与自行开发指南

ContextParade 目前提供原生 macOS 13+ 安装包。由于本项目采用 **MIT 开源协议**，全部 8 套分层皮肤素材（`skins/`）、`skin.json` 骨骼配置、红绿灯阈值、公历/农历自动切肤排期及通用 `progress.json` 协议均 **100% 跨平台可复用**，**非常欢迎 Windows 用户直接基于本仓库底层资产在 Windows 环境下自行开发（含一键 AI 编程移植提示词）或提交 PR**：

- 完整移植规范与 AI 编程一键启动提示词：[`docs/WINDOWS_PORT_GUIDE.md`](docs/WINDOWS_PORT_GUIDE.md)
- 为官方 Windows 版点 👍 投票，或分享你的社区移植版：[Issue #1](https://github.com/goodgohain365/ContextParade/issues/1)

---

## 开源协议与版权说明

- 本项目源码与 8 套原创皮肤素材均基于 [MIT License](LICENSE) 开源。
- 全部皮肤的素材来源与制作记录见 [`CREDITS.md`](CREDITS.md)。
