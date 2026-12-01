# TokyoNightUI — TokyoNight Storm Suite for World of Warcraft: Forever

[![Release](https://img.shields.io/github/v/release/terryhall/TokyoNightUI?style=flat-square&color=7aa2f7)](https://github.com/terryhall/TokyoNightUI/releases)
[![WoW Version](https://img.shields.io/badge/WoW%3A%20Forever-1.60.1%20(16001)-bb9af7?style=flat-square)](https://github.com/terryhall/TokyoNightUI)
[![License: MIT](https://img.shields.io/badge/License-MIT-9ece6a?style=flat-square)](LICENSE)

**TokyoNightUI** is a lightweight (~24 KB), zero-bloat UI overhaul built specifically for **World of Warcraft: Forever (`1.60.1` / `Interface: 16001`)**. Designed around high-clarity Battleground, dungeon, and open-world readability with a **TokyoNight Storm** aesthetic (`#1a1b26` glass panels, `#414868` 1px borders, `#7aa2f7` / `#bb9af7` / `#7dcfff` accents).

---

## Features

- **TokyoNight Storm Theme Engine (`Core.lua`):** Instant theme switching between **TokyoNight Storm**, **Obsidian Glass**, and **Warm Daybreak**, with an **8px magnetic grid-snapping** layout editor (`/tnui unlock`).
- **Overhauled TokyoNight Chat (`Chat.lua`):** Floating `#1a1b26` glass chat frame, `#24283b` edit box with `#7aa2f7` focus border, muted `#565f89` timestamps, shortened channel tags (`[G]`, `[P]`, `[R]`), class-colored player names, and mouse-wheel scrolling.
- **Centralized Buffs & Target Debuffs (`Auras.lua`):** Replaces the distant top-right buff bar with **Player Buffs/Procs** directly above your Player frame and **Target Debuffs** directly above your Target frame—sorting your own debuffs first (`#f7768e` border) and color-coding dispel types (`Magic`, `Curse`, `Disease`, `Poison`).
- **Combat-Safe Unit Frames (`UnitFrames.lua`):** `SecureUnitButtonTemplate` Player, Target (with interruptible vs. uninterruptible enemy cast bar), Target-of-Target, and Pet frames engineered to avoid WoW: Forever combat secret-value tainting.
- **Unified Party & 10/25/40-Man Raid Grid (`GroupFrames.lua`):** Automatically toggles between detailed 5-man Party frames (`TNK`/`HEL` role badges + power bars) and a compact 5×8 Raid/BG grid with out-of-range dimming.
- **All-in-One Searchable Bag (`Bags.lua`):** Replaces all 5 individual bags with a single unified grid featuring item-quality borders, live search dimming, one-click **Sort**, **Sell Junk**, and free-slot tracking.
- **Center Cooldown & Swing HUD (`Cooldowns.lua`, `HUD.lua`):** Auto-tracking cooldown bar, class-colored player cast/channel bar, auto-attack/shoot swing timer, square minimap with XP strip, top info pill (`FPS`, `ms`, `Gold`, `Coords`), and cinematic AFK mode.
- **Mouseover Tooltips + Auto Gear Compare (`Tooltips.lua`):** TokyoNight tooltips with class colors, guild tags, `Targeting: YOU` indicator, item level, and automatic equipped-item comparison without holding `Shift`.
- **Built-In QoL:** Fast auto-loot, automatic grey junk selling, and guild-first auto-repair.

---

## Installation

1. Download the latest `TokyoNightUI-vX.X.X.zip` from [Releases](https://github.com/terryhall/TokyoNightUI/releases) or [CurseForge](https://www.curseforge.com/wow/addons/tokyonightui).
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
| `/tnui reset` | Resets all saved frame positions to defaults and reloads the UI. |

---

## License

Released under the [MIT License](LICENSE).
