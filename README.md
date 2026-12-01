<p align="center"><img src="docs/logo/logo-400.png" alt="TokyoNightUI logo" width="160"></p>

# TokyoNightUI

[![Release](https://img.shields.io/github/v/release/terryhh/TokyoNightUI?style=flat-square&color=82aaff)](https://github.com/terryhh/TokyoNightUI/releases)
[![WoW Version](https://img.shields.io/badge/WoW%3A%20Forever-1.60.1%20(16001)-c099ff?style=flat-square)](https://github.com/terryhh/TokyoNightUI)
[![License: MIT](https://img.shields.io/badge/License-MIT-c3e88d?style=flat-square)](LICENSE)

**The TokyoNight Moon look of your terminal and neovim, in World of Warcraft: Forever.** Flat tiles with 1px borders, JetBrains Mono everywhere, a lualine-style statusline, and a calm Moon palette.

TokyoNightUI is lightweight and built for dungeons and battlegrounds. It **restyles Blizzard's own frames** wherever it can, so the information you rely on in combat stays live and accurate, and every element can be moved in **Edit Mode**.

![TokyoNightUI in combat](docs/screenshots/overview.jpg)

---

## Screenshots

| Statusline & buffs | Minimap & XP |
| :---: | :---: |
| ![Statusline and buffs](docs/screenshots/statusline.png) | ![Minimap and XP bar](docs/screenshots/minimap.jpg) |
| **Bag & tooltips** | **Control Center (`/tnui`)** |
| ![Bag and item tooltip](docs/screenshots/bags.jpg) | ![Control Center](docs/screenshots/config.jpg) |

---

## Features

**Look**
- **TokyoNight Moon** theme by default (Storm, Obsidian and Daybreak also included), matching folke/tokyonight.nvim
- **JetBrains Mono** throughout: frames, chat, tooltips, timers (bundled, SIL OFL)
- Class and power colours drawn from the Moon palette
- **Statusline** at the top: zone (green friendly, red hostile, yellow contested, teal sanctuary), coordinates, FPS, latency and gold

**Layout** (the default; move anything in Edit Mode)
- Two **3×12 action bar sets** side by side at the bottom: bars 1–3 on the left, bars 4–6 on the right. Your keybinds and paging are unchanged.
- **Player and target frames** above them, edges lined up with the bar sets, with pet and target-of-target rows; **focus frame** on the target side
- **Cast bars** between the player and target frames: yours, with the target's just above for interrupts
- **Your buffs and debuffs** top centre, under the statusline, larger than default

**Blizzard frames, restyled (always live in combat)**
- **Party and raid frames:** Blizzard's raid-style frames with flat Moon fills, 1px borders and mono names. Debuffs, dispels, absorbs, heal prediction, private auras, range, role and aggro all stay live.
- **Cooldown Manager**, **swing timers**, **pet and stance bars**, **action buttons**, **tooltips**, **chat**, **nameplates** and the **minimap header**

**Quality of life**
- **Dock** at the bottom right: bag button with free-slot count, and a menu button for Blizzard's menu bar
- Bag window with search, sort, sell junk, and your equipped bags in its header
- Item level and auto gear comparison on tooltips; short chat channel tags (`[G]`, `[P]`, `[2. Trade]`) and timestamps
- Auto-sell greys, auto-repair (guild bank first), fast loot, XP bar under the minimap

---

## Installation

1. Download `TokyoNightUI-vX.X.X.zip` from [Releases](https://github.com/terryhh/TokyoNightUI/releases) or [CurseForge](https://www.curseforge.com/wow/addons/tokyonightui).
2. Extract the **`TokyoNightUI`** folder into your WoW: Forever AddOns folder:
   - **macOS:** `/Applications/World of Warcraft/_forever_/Interface/AddOns/`
   - **Windows:** `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
3. **Restart the game** (a `/reload` won't load the bundled font the first time).

### First-time setup (Edit Mode)

- **Party Frames:** tick **Use Raid-Style Party Frames**. TokyoNightUI restyles that version.
- Place the **Cooldown Manager**, **Swing Timer** and **Pet Bar** where you like. The band between the bars and the unit frames is a good spot.

---

## Moving things

Open **Edit Mode** (Esc → Edit Mode). Every TokyoNightUI element shows a blue box you can drag, with 8px snapping, next to Blizzard's own. Closing Edit Mode locks everything. Positions are saved per character; `/tnui reset` returns to the default layout.

---

## Slash commands

| Command | What it does |
| :--- | :--- |
| `/tnui` | Opens the Control Center (theme and module toggles) |
| `/tnui unlock` | Shows the move boxes without opening Edit Mode; run again to lock |
| `/tnui test` | Previews the cast bar |
| `/tnui bags` | Toggles the bag window |
| `/tnui reset` | Restores the default layout and reloads |
| `/tnui inspect` | Prints the frame under your mouse (handy for bug reports) |
| `/tnui version` | Prints the installed version |

---

## Compatibility

Built for **World of Warcraft: Forever** (`Interface: 16001`), which runs on Blizzard's modern client. If another addon replaces the same frames (action bars, unit frames, bags), turn off the matching module in `/tnui` or the other addon.

---

## Releasing (maintainers)

Releases are built by [BigWigsMods/packager](https://github.com/BigWigsMods/packager) in GitHub Actions (`.github/workflows/release.yml`):

1. Add `## X-Curse-Project-ID: <id>` to `TokyoNightUI.toc` (the ID is on the CurseForge project page).
2. Add a CurseForge API token as the repo secret `CF_API_KEY` (CurseForge → Account → API Tokens).
3. Update `CHANGELOG.md`, then tag and push: `git tag v2.3.0 && git push origin v2.3.0`.

The packager sets the version in the `.toc` from the tag, zips one `TokyoNightUI/` folder (without `docs/`, `scripts/` or `.github/`), uploads it to CurseForge and creates a GitHub Release. To build the zip locally: `./scripts/package.sh` → `dist/TokyoNightUI-<version>.zip`.

---

## License

[MIT](LICENSE). JetBrains Mono is included under the [SIL Open Font License](Media/JetBrainsMono-OFL.txt).
