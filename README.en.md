<p align="center">
  <img src=".github/assets/ut-cbyt-team.png" alt="UT-CBYT-Team" width="96" />
</p>

<h1 align="center">Cyan Bide Your Time</h1>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL--3.0--only-blue.svg" alt="License: AGPL-3.0-only" /></a>
  <a href="LICENSE-ASSETS"><img src="https://img.shields.io/badge/Assets-CC%20BY--NC%204.0-lightgrey.svg" alt="Assets: CC BY-NC 4.0" /></a>
  <a href="project.godot"><img src="https://img.shields.io/badge/Godot-4.8-478cbf.svg" alt="Godot 4.8" /></a>
  <a href="https://github.com/UT-CBYT-Team/undertale-cyan-bide-your-time/actions/workflows/ci.yml"><img src="https://github.com/UT-CBYT-Team/undertale-cyan-bide-your-time/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
</p>

<p align="center">
  <a href="README.md">简体中文</a> | <strong>English</strong>
</p>

<p align="center">
  <a href="#features">Features</a> · <a href="#architecture">Architecture</a> · <a href="#quick-start">Quick Start</a> · <a href="#documentation">Documentation</a> · <a href="#license">License</a>
</p>

Cyan Bide Your Time (《静待佳机》) is an Undertale fan game built with Godot 4.8 and GDScript, featuring an overworld and turn-based bullet-hell battles. This repository is the project's main code repository and the source for all releases.

## Features

- **Battle system**: FIGHT / ACT / ITEM / MERCY menus, red soul movement, slash attacks with hit/MISS feedback, damage numbers, enemy HP, dialogue bubbles and bullet-hell turns.
- **Encounters**: Two playable encounters (Bamboo and Lumi) plus EncounterTest and EncounterExample template scenes for reference.
- **Overworld**: Room transitions, save points, boxes, signs, encounter triggers and an item panel.
- **Global singletons**: Autoloads such as `GameData`, `ItemDB`, `TelephoneDB`, `BattleData` and `SceneManager` manage player stats, inventory, phone numbers and battle state; saves are written to `user://save.ini`.
- **Item system**: Item metadata and effect logic are separated. See the [item data guide](Docs/ITEM_DATA_GUIDE.md) (Chinese).

## Architecture

```mermaid
flowchart TB
  subgraph Entry["Entry and Scene Flow"]
    MenuScene["Title menu menu.tscn"]
    SceneManager["SceneManager (Autoload)<br/>Scene switching / fade / spawn_id"]
    Overworld["Overworld room Rooms/RoomTest1"]
    EncounterTrigger["EncounterTrigger"]
    BattleScene["Battle scene"]
    MenuScene --> Overworld
    Overworld --> EncounterTrigger --> SceneManager
    SceneManager --> BattleScene
    BattleScene -->|"Battle ends or flee"| Overworld
  end

  subgraph OverworldLayer["Overworld"]
    Frisk["Frisk controller"]
    Objects["Interactive objects<br/>Save points / boxes / signs / triggers"]
    OverworldUI["OverworldUIManager (Autoload)<br/>Menu / item / box / save / phone panels"]
    Dialog["OverworldDialogManager (Autoload)<br/>Queued dialogue / choices"]
    Overworld --- Frisk
    Overworld --- Objects
    Frisk --> OverworldUI
    Frisk --> Dialog
  end

  subgraph BattleLayer["Battle system"]
    BattleBase["Battle base class Scripts/Battle/battle_base.gd"]
    BattleState["BattleData (Autoload)<br/>state / button_state"]
    BattleMenu["BattleMenu controller<br/>FIGHT / ACT / ITEM / MERCY"]
    EncBamboo["EncounterBamboo"]
    EncLumi["EncounterLumi"]
    TurnBamboo["BambooTurn + BambooBullet"]
    TurnLumi["LumiTurn + LumiBullet"]
    BattleScene --> BattleBase
    BattleBase --> EncBamboo
    BattleBase --> EncLumi
    BattleMenu <--> BattleState
    EncBamboo --> TurnBamboo
    EncLumi --> TurnLumi
  end

  subgraph Shared["Autoload Singletons and Data"]
    GameData["GameData (Autoload)<br/>Player stats / inventory / phones / user://save.ini"]
    ItemDB["ItemDB (Autoload)"]
    PhoneDB["TelephoneDB (Autoload)"]
    Items["Scripts/Items/*"]
    Phones["Scripts/Telephones/*"]
    Sound["GlobalSoundPlayer (Autoload)"]
    GameData <--> ItemDB
    GameData <--> PhoneDB
    ItemDB --> Items
    PhoneDB --> Phones
  end

  BattleBase --> GameData
  OverworldUI --> GameData
  Dialog --> GameData
```

In short: `SceneManager` handles scene transitions and encounter cut-in animations; the overworld and battles share `GameData` as the single source of truth for player state; battle scenes extend the `Battle` base class and are driven by `BattleMenu` and the `BattleData` state machine, while individual encounters only implement base-class hooks and enemy turns.

## Quick Start

Requirements: Godot 4.8 standard build (not the .NET build).

```bash
# Run the project
godot --path .

# Or open it in the editor
godot --editor --path .
```

On first open, Godot imports assets and creates the `.godot/` cache (ignored by `.gitignore`).

## Controls

| Action | Key |
| :--- | :--- |
| Confirm | Z |
| Cancel | X |
| Menu | C |
| Move | Arrow keys / WASD |
| Toggle fullscreen | F4 |
| Reload scene (debug) | F2 |

## Documentation

- [Bamboo encounter guide](Docs/BAMBOO_Encounter_Guide.md) (Chinese)
- [Item data guide](Docs/ITEM_DATA_GUIDE.md) (Chinese)
- Collaboration rules: [AGENTS.md](AGENTS.md) (Chinese)
- Repository standard manifest: [.github/repo-standard.json](.github/repo-standard.json)

## Repository Layout

- `AutoLoad/`: global Autoload singletons (scene management, save data, item/phone databases, UI and audio management)
- `Scenes/`: battle, character, room, menu, object and trigger scenes
- `Scripts/`: battle, turn and item base scripts
- `Assets/`: fonts, sound effects and sprites
- `Docs/`: development docs (excluded from Godot import via `.gdignore`)
- `tools/`: repository standard validation scripts and local maintenance guard
- `.github/`: repository standard manifest and CI workflow

## Repository Checks

This repository follows the general repository standard (Schema-as-Source) and requires Node.js 24+ and pnpm 12.6+:

```bash
pnpm install --frozen-lockfile --ignore-scripts
pnpm run check
```

## Release and Build

Releases are built by [`.github/workflows/release.yml`](.github/workflows/release.yml):

- Pushing a tag such as `v1.0.0` builds all packages and creates a GitHub Release; versions with a SemVer pre-release suffix (e.g. `-rc.1` in `v1.0.0-rc.1`) are marked as Pre-release automatically (hyphens in `+` build metadata do not count);
- Running the `发版构建` workflow manually (`workflow_dispatch`) lets you choose:
  - **演练（仅构建）** (dry run): build artifacts only, no Release (version may be left empty);
  - **Pre-release（预发布）**: build and create a pre-release (version required);
  - **正式发版** (release): build and create a full release (version required);
- Each output is uploaded as its own Actions artifact and also attached to the GitHub Release:
  - Windows: `windows-x86_64-exe`, `windows-x86_64-zip`, `windows-arm64-exe`, `windows-arm64-zip`
  - Linux: `linux-{x86_64,arm64,armhf}-{appimage,deb,rpm}` (9 artifacts)
  - macOS: `macos-dmg`
- Package formats and architectures:
  - **Windows**: standalone `.exe` and `.zip` for x86_64 and ARM64
  - **Linux**: `.AppImage`, `.deb`, `.rpm` for x86_64, ARM64 (ARMv8) and ARMhf (ARMv7 32-bit hard-float); the exported binary directly links only glibc `libc`/`libm` (`.deb` depends on `libc6`) and declares common desktop graphics/audio libraries (X11/Wayland, OpenGL/EGL, Fontconfig, PulseAudio/ALSA, udev, libdecor, etc.); `.rpm` uses automatic dependency discovery; `.AppImage` uses the host's desktop graphics/audio libraries and is intended for standard desktop distributions
  - **macOS**: universal `.dmg` (contains arm64 and x86_64; ad-hoc signed, not notarized; may need to be allowed in Privacy & Security on first launch)
  - Windows ARMv7 is not supported by Godot 4.8 official export templates; ARMv7 desktop targets are covered by Linux ARMhf

Local export presets live in [`export_presets.cfg`](export_presets.cfg) (Linux / Linux ARM64 / Linux ARM32 / Windows Desktop / Windows Desktop ARM64 / macOS); CI helper scripts live in `tools/ci/`.

## License

> **For video creators and fan artists**: read the [Fan Content & Asset Usage Policy](FAN_CONTENT_POLICY.md) first — regular platform creator incentives and tips are exempted; follow the attribution and rules to publish fan works.

- **Code** (GDScript scripts, scenes and project config, validation tools and workflows): [GNU AGPL v3.0](LICENSE) (`AGPL-3.0-only`).
- **Art, audio, text and documentation assets** (fonts, sound effects and sprites under `Assets/`, plus text and images in `Docs/`, etc.): [CC BY-NC 4.0](LICENSE-ASSETS) (Attribution-NonCommercial 4.0 International).
- **Fan content and derivative works**: see the [Fan Content & Asset Usage Policy](FAN_CONTENT_POLICY.md) (Chinese) for attribution, permitted platform revenue, and prohibited commercial uses.
- Fonts, sound effects and sprites may originate from third parties or the original Undertale game; all rights remain with their respective owners. Verify authorization before redistributing or using them commercially.
