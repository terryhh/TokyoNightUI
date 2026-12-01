<p align="center"><img src="docs/logo/logo-400.png" alt="TokyoNightUI logo" width="160"></p>

# TokyoNightUI — TokyoNight Storm Suite for World of Warcraft: Forever

[![Release](https://img.shields.io/github/v/release/terryhh/TokyoNightUI?style=flat-square&color=7aa2f7)](https://github.com/terryhh/TokyoNightUI/releases)
[![WoW Version](https://img.shields.io/badge/WoW%3A%20Forever-1.60.1%20(16001)-bb9af7?style=flat-square)](https://github.com/terryhh/TokyoNightUI)
[![License: MIT](https://img.shields.io/badge/License-MIT-9ece6a?style=flat-square)](LICENSE)

**TokyoNightUI** is a lightweight, dependency-free UI overhaul built specifically for **World of Warcraft: Forever (`1.60.1` / `Interface: 16001`)**. Designed around high-clarity Battleground, dungeon, and open-world readability with a **TokyoNight Storm** aesthetic (`#1a1b26` glass panels, `#414868` 1px borders, `#7aa2f7` / `#bb9af7` / `#7dcfff` accents).

![TokyoNightUI overview](docs/screenshots/overview.png)

---

## Screenshots

| Unit frames, auras & cast bar | Party / raid grid |
| :---: | :---: |
| ![Unit frames](docs/screenshots/unitframes.png) | ![Raid grid](docs/screenshots/raid.png) |
| **All-in-one bag** | **Chat & tooltips** |
| ![Bag](docs/screenshots/bags.png) | ![Chat](docs/screenshots/chat.png) |
| **Control Center** | **Layout editor (`/tnui unlock`)** |
| ![Control Center](docs/screenshots/config.png) | ![Unlock mode](docs/screenshots/unlock.png) |

---

## Features

- **TokyoNight Storm Theme Engine (`Core.lua`):** Instant theme switching between **TokyoNight Storm**, **Obsidian Glass**, and **Warm Daybreak**, with an **8px magnetic grid-snapping** layout editor (`/tnui unlock`).
- **Overhauled TokyoNight Chat (`Chat.lua`):** Floating `#1a1b26` glass chat frame, `#24283b` edit box with `#7aa2f7` focus border, muted `#565f89` timestamps, shortened channel tags (`[G]`, `[P]`, `[R]`), class-colored player names, and mouse-wheel scrolling.
- **Centralized Buffs & Target Debuffs (`Auras.lua`):** Replaces the distant top-right buff bar with **Player Buffs/Procs** directly above your Player frame and **Target Debuffs** directly above your Target frame—sorting your own debuffs first (`#f7768e` border) and color-coding dispel types (`Magic`, `Curse`, `Disease`, `Poison`).
- **Combat-Safe Unit Frames (`UnitFrames.lua`):** `SecureUnitButtonTemplate` Player, Target (with interruptible vs. uninterruptible enemy cast bar), Target-of-Target, and Pet frames engineered to avoid WoW: Forever combat secret-value tainting.
- **Unified Party & 10/25/40-Man Raid Grid (`GroupFrames.lua`):** Automatically toggles between detailed 5-man Party frames (`TNK`/`HEL` role badges + power bars) and a compact 5×8 Raid/BG grid with out-of-range dimming.
- **All-in-One Searchable Bag (`Bags.lua`):** Replaces all 5 individual bags with a single unified grid featuring item-quality borders, live search dimming, one-click **Sort**, **Sell Junk**, and free-slot tracking.
- **Center Cooldown & Swing HUD (`Cooldowns.lua`, `HUD.lua`):** Auto-tracking cooldown bar, player cast/channel bar with pushback tracking, auto-attack/shoot swing timer, square minimap with XP strip, top info pill (`FPS`, `ms`, `Gold`, `Coords`), and cinematic AFK mode.
- **Mouseover Tooltips + Auto Gear Compare (`Tooltips.lua`):** TokyoNight tooltips with class colors, guild tags, `Targeting: YOU` indicator, item level, and automatic equipped-item comparison without holding `Shift`.
- **Built-In QoL:** Fast auto-loot, automatic grey junk selling, and guild-first auto-repair.

---

## Installation

1. Download the latest `TokyoNightUI-vX.X.X.zip` from [Releases](https://github.com/terryhh/TokyoNightUI/releases) or [CurseForge](https://www.curseforge.com/wow/addons/tokyonightui).
2. Extract the **`TokyoNightUI`** folder into your WoW: Forever AddOns directory:
   - **macOS:** `~/Applications/World of Warcraft/_forever_/Interface/AddOns/TokyoNightUI`
   - **Linux (Steam/Proton):** `<SteamLibrary>/steamapps/compatdata/<AppID>/pfx/drive_c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/TokyoNightUI`
   - **Windows:** `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\TokyoNightUI`
3. Restart WoW: Forever (or `/reload` if already logged in).

---

## Slash Commands

| Command | Description |
| :--- | :--- |
| `/tnui` or `/tokyonightui` | Opens the **TokyoNightUI Control Center** (themes, module toggles, layout controls). |
| `/tnui unlock` | Unlocks all frames with **8px grid-snapping** drag overlays. Run again to lock. |
| `/tnui test` | Triggers a live cast bar preview to align your center HUD out of combat. |
| `/tnui bags` | Toggles the unified All-in-One Inventory window. |
| `/tnui version` | Prints the installed version. |
| `/tnui reset` | Resets all saved frame positions to defaults and reloads the UI. |

---

## Releasing (maintainers)

Releases are built by [BigWigsMods/packager](https://github.com/BigWigsMods/packager) in GitHub Actions (`.github/workflows/release.yml`):

1. Add `## X-Curse-Project-ID: <id>` to `TokyoNightUI.toc` (the ID is on the CurseForge project page).
2. Add a CurseForge API token as the repo secret `CF_API_KEY` (CurseForge → Account → API Tokens).
3. Update `CHANGELOG.md`, then tag and push: `git tag v2.3.0 && git push origin v2.3.0`.

The packager replaces `@project-version@` in the `.toc` with the tag, zips a single `TokyoNightUI/` folder (excluding `docs/`, `scripts/`, `.github/`), uploads it to CurseForge, and creates a GitHub Release.

To build the zip locally without uploading: `./scripts/package.sh` → `dist/TokyoNightUI-<version>.zip`.

---

## License

Released under the [MIT License](LICENSE).
