<p align="center">
  <img src=".github/assets/ut-cbyt-team.png" alt="UT-CBYT-Team 组织头像" width="96" />
</p>

<h1 align="center">静待佳机 · Cyan Bide Your Time</h1>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL--3.0--only-blue.svg" alt="License: AGPL-3.0-only" /></a>
  <a href="LICENSE-ASSETS"><img src="https://img.shields.io/badge/Assets-CC%20BY--NC%204.0-lightgrey.svg" alt="Assets: CC BY-NC 4.0" /></a>
  <a href="project.godot"><img src="https://img.shields.io/badge/Godot-4.8-478cbf.svg" alt="Godot 4.8" /></a>
  <a href="https://github.com/UT-CBYT-Team/undertale-cyan-bide-your-time/actions/workflows/ci.yml"><img src="https://github.com/UT-CBYT-Team/undertale-cyan-bide-your-time/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
</p>

<p align="center">
  <strong>简体中文</strong> | <a href="README.en.md">English</a>
</p>

<p align="center">
  <a href="#特性">特性</a> · <a href="#架构">架构</a> · <a href="#快速开始">快速开始</a> · <a href="#文档">文档</a> · <a href="#许可">许可</a>
</p>

《静待佳机》（Cyan Bide Your Time）是基于 Godot 4.8 与 GDScript 开发的《Undertale》同人游戏，包含大地图探索与回合制弹幕战斗。本仓库为本项目的主代码仓库，后续版本发布均从此仓库进行。

## 特性

- **战斗系统**：FIGHT / ACT / ITEM / MERCY 四分支菜单、红心 Soul 移动、斩击与命中/MISS、伤害数字、敌人 HP、对话气泡与弹幕回合。
- **遭遇战**：Bamboo（竹小筒）、Lumi 两场遭遇战，另含 EncounterTest 与 EncounterExample 模板场景供参考。
- **大地图**：房间切换、存档点、箱子、告示牌、遭遇触发器与物品面板。
- **全局单例**：`GameData`、`ItemDB`、`TelephoneDB`、`BattleData`、`SceneManager` 等 Autoload 管理玩家数值、背包、电话号码与战斗状态；存档写入 `user://save.ini`。
- **物品系统**：物品资料与效果逻辑分离，详见 [物品数据指南](Docs/ITEM_DATA_GUIDE.md)。

## 架构

```mermaid
flowchart TB
  subgraph Entry["入口与场景流转"]
    MenuScene["标题菜单 menu.tscn"]
    SceneManager["SceneManager（Autoload）<br/>场景切换 / 淡入淡出 / spawn_id"]
    Overworld["大地图房间 Rooms/RoomTest1"]
    EncounterTrigger["遭遇触发器 EncounterTrigger"]
    BattleScene["战斗场景 Battle"]
    MenuScene --> Overworld
    Overworld --> EncounterTrigger --> SceneManager
    SceneManager --> BattleScene
    BattleScene -->|"战斗结束或逃跑"| Overworld
  end

  subgraph OverworldLayer["大地图探索"]
    Frisk["Frisk 角色控制"]
    Objects["交互对象<br/>存档点 / 箱子 / 告示牌 / 触发器"]
    OverworldUI["OverworldUIManager（Autoload）<br/>菜单 / 物品 / 箱子 / 存档 / 电话面板"]
    Dialog["OverworldDialogManager（Autoload）<br/>队列对话 / 选项"]
    Overworld --- Frisk
    Overworld --- Objects
    Frisk --> OverworldUI
    Frisk --> Dialog
  end

  subgraph BattleLayer["战斗系统"]
    BattleBase["Battle 基类 Scripts/Battle/battle_base.gd"]
    BattleState["BattleData（Autoload）<br/>state / button_state"]
    BattleMenu["BattleMenu 主控制器<br/>FIGHT / ACT / ITEM / MERCY"]
    EncBamboo["EncounterBamboo 竹小筒遭遇战"]
    EncLumi["EncounterLumi 遭遇战"]
    TurnBamboo["BambooTurn + BambooBullet"]
    TurnLumi["LumiTurn + LumiBullet"]
    BattleScene --> BattleBase
    BattleBase --> EncBamboo
    BattleBase --> EncLumi
    BattleMenu <--> BattleState
    EncBamboo --> TurnBamboo
    EncLumi --> TurnLumi
  end

  subgraph Shared["全局单例与数据"]
    GameData["GameData（Autoload）<br/>玩家数值 / 背包 / 电话 / user://save.ini"]
    ItemDB["ItemDB（Autoload）"]
    PhoneDB["TelephoneDB（Autoload）"]
    Items["Scripts/Items/*"]
    Phones["Scripts/Telephones/*"]
    Sound["GlobalSoundPlayer（Autoload）"]
    GameData <--> ItemDB
    GameData <--> PhoneDB
    ItemDB --> Items
    PhoneDB --> Phones
  end

  BattleBase --> GameData
  OverworldUI --> GameData
  Dialog --> GameData
```

核心思路：`SceneManager` 负责场景流转与遭遇切入演出；大地图与战斗共用 `GameData` 作为玩家状态唯一事实源；战斗场景继承 `Battle` 基类，由 `BattleMenu` 与 `BattleData` 状态机驱动，具体遭遇战只实现基类钩子与敌人回合。

## 快速开始

环境：Godot 4.8 标准版（非 .NET 版）。

```bash
# 直接运行项目
godot --path .

# 或在编辑器中打开
godot --editor --path .
```

首次打开时 Godot 会自动导入资源并生成 `.godot/` 缓存（已被 `.gitignore` 忽略）。

## 操作

| 动作 | 按键 |
| :--- | :--- |
| 确认 | Z |
| 取消 | X |
| 菜单 | C |
| 移动 | 方向键 / WASD |
| 切换全屏 | F4 |
| 重新载入场景（调试） | F2 |

## 文档

- [Bamboo 遭遇战开发指南](Docs/BAMBOO_Encounter_Guide.md)
- [物品系统数据指南](Docs/ITEM_DATA_GUIDE.md)
- 仓库协作约定：[AGENTS.md](AGENTS.md)
- 仓库标准声明：[.github/repo-standard.json](.github/repo-standard.json)

## 目录结构

- `AutoLoad/`：全局 Autoload 单例（场景管理、存档数据、物品/电话数据库、UI 与音频管理）
- `Scenes/`：战斗、角色、房间、菜单、对象与触发器场景
- `Scripts/`：战斗、回合与物品基类脚本
- `Assets/`：字体、音效与精灵资源
- `Docs/`：开发文档（通过 `.gdignore` 避免 Godot 导入）
- `tools/`：仓库标准校验脚本与本地维护守卫
- `.github/`：仓库标准声明与 CI 工作流

## 仓库校验

本仓库接入通用仓库规范（Schema-as-Source），需要 Node.js 24+ 与 pnpm 12.6+：

```bash
pnpm install --frozen-lockfile --ignore-scripts
pnpm run check
```

## 发布与构建

发版由 [`.github/workflows/release.yml`](.github/workflows/release.yml) 自动完成：

- 推送形如 `v1.0.0` 的标签会自动构建并创建 GitHub Release；版本号带 SemVer 预发布后缀（如 `v1.0.0-rc.1` 的 `-rc.1`）时自动标记为 Pre-release（`+` 后构建元数据中的连字符不算）；
- 在 Actions 页面手动运行「发版构建」工作流（`workflow_dispatch`）可选择：
  - **演练（仅构建）**：只构建产物，不创建 Release（版本号可留空）；
  - **Pre-release（预发布）**：构建产物并创建预发布 Release（需填写版本号）；
  - **正式发版**：构建产物并创建正式 Release（需填写版本号）；
- 每个产物单独上传为 Actions Artifact，并同时作为 Release 资产上传：
  - Windows：`windows-x86_64-exe`、`windows-x86_64-zip`、`windows-arm64-exe`、`windows-arm64-zip`
  - Linux：`linux-{x86_64,arm64,armhf}-{appimage,deb,rpm}`（共 9 个产物）
  - macOS：`macos-dmg`
- 安装包格式与架构：
  - **Windows**：x86_64 与 ARM64 的单文件 `.exe` 与 `.zip`
  - **Linux**：x86_64、ARM64（ARMv8）与 ARMhf（ARMv7 32 位硬浮点）的 `.AppImage`、`.deb`、`.rpm`；导出程序仅直接链接 glibc 的 `libc`/`libm`（`.deb` 依赖 `libc6`），并声明常见桌面图形/音频库依赖（X11/Wayland、OpenGL/EGL、Fontconfig、PulseAudio/ALSA、udev、libdecor 等）；`.rpm` 使用自动依赖发现；`.AppImage` 使用宿主机的桌面图形/音频库，建议在常规桌面发行版上运行
  - **macOS**：通用版 `.dmg`（包含 arm64 与 x86_64，ad-hoc 签名、未公证；首次打开可能需要在「隐私与安全性」中放行）
  - Windows ARMv7 不在 Godot 4.8 官方导出模板支持范围内；ARMv7 桌面目标由 Linux ARMhf 覆盖

本地导出预设见 [`export_presets.cfg`](export_presets.cfg)（Linux / Linux ARM64 / Linux ARM32 / Windows Desktop / Windows Desktop ARM64 / macOS），CI 辅助脚本位于 `tools/ci/`。

## 许可

> **给视频 / 二创 UP 主**：请先看 [二次创作与素材使用说明](FAN_CONTENT_POLICY.md)——平台常规激励与打赏均已豁免，满足署名与规则即可发布二创。

- **代码**（GDScript 脚本、场景与工程配置、校验工具与工作流等）：[GNU AGPL v3.0](LICENSE)（`AGPL-3.0-only`）。
- **美术、音频、文字与文档资产**（`Assets/` 下的字体、音效与精灵，以及 `Docs/` 等文字与图片内容）：[CC BY-NC 4.0](LICENSE-ASSETS)（署名-非商业性使用 4.0 国际）。
- **二次创作与素材使用**：参见 [二次创作与素材使用说明](FAN_CONTENT_POLICY.md)（Fan Content & Asset Usage Policy），了解允许的署名、平台收益与明确禁止的商业行为。
- 字体、音效与精灵等资源可能来自第三方或原作《Undertale》，其权利归各自权利人所有；再分发或商用前请自行确认授权范围。
