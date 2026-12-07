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

| Statusline & buffs | Clean minimap & XP/Rep bar |
| :---: | :---: |
| ![Statusline and buffs](docs/screenshots/statusline.png) | ![Clean minimap and XP bar](docs/screenshots/minimap.jpg) |
| **Action bars, cooldowns & unit frames** | **Party frames** |
| ![Action bars and unit frames](docs/screenshots/bars.jpg) | ![Party frames](docs/screenshots/party.png) |
| **Chat (channel-colored input)** | **Bag & tooltips** |
| ![Chat with channel border](docs/screenshots/chat.jpg) | ![Bag and item tooltip](docs/screenshots/bags.jpg) |
| **Out-of-combat fade (opt-in)** | **Control Center (`/tnui`)** |
| ![Minimal out-of-combat fade](docs/screenshots/idle.jpg) | ![Control Center](docs/screenshots/config.jpg) |

---

## Features

**Look**
- **TokyoNight Moon** theme by default (Storm, Obsidian and Daybreak also included), matching folke/tokyonight.nvim, with a live **panel opacity** slider (default 70% dark glass) in `/tnui`
- **JetBrains Mono** throughout: frames, chat, tooltips, timers (bundled, SIL OFL)
- Class and power colours drawn from the Moon palette
- **Statusline** at the top: zone (green friendly, red hostile, yellow contested, teal sanctuary), coordinates, FPS, latency and gold

**Blizzard frames, restyled (native Edit Mode & always live in combat)**
- **Action bars, pet bar, stance bar, bag bar and micro menu:** visual-only restyle (flat Moon slots, square icons, compact mono keybinds, gryphons and slot dividers stripped). Blizzard's Edit Mode owns position, size, rows/columns and drag-and-drop natively. Optional **fade bars out of combat** gently dims all action bars, pet/stance bars, cooldowns and totems until combat, targeting or hover.
- **Player, target, focus, pet and target-of-target frames:** Blizzard's native unit frames restyled with flat Moon bars, tinted frame chrome, mono text and themed target/focus buffs, debuffs and cast bars — live in combat and movable in Edit Mode.
- **Cast bars:** Blizzard's native `PlayerCastingBarFrame` and enemy cast bars restyled flat in Moon colours.
- **Party and raid frames:** Blizzard's raid-style frames with flat Moon fills, 1px borders and mono names. Debuffs, dispels, absorbs, heal prediction, private auras, range, role and aggro all stay live.
- **Buffs and debuffs:** Blizzard's native buff and debuff frames tucked top centre under the statusline (until you move them in Edit Mode), always live in combat.
- **Swing timers & Cooldown Manager:** Blizzard's native swing timers (slim 15px flat Moon bars, colour-coded for main hand / off hand / ranged) and Cooldown Manager icons restyled in place.
- **Tooltips, chat, nameplates and minimap:** flat TokyoNight nameplates with subtle cyan target borders and enlarged (`1.25x`) high-contrast mob debuff timers; channel-colored chat input borders and optional idle backdrop fade; clean square minimap with hover-faded buttons and optional hidden duplicate header.
- **LibSharedMedia-3.0 support:** automatically registers `TokyoNight Mono` and `TokyoNight Flat` when LibSharedMedia is installed so other addons match seamlessly.

**Quality of life**
- Compact **dock** at the bottom right: bag button (with free-slot count) and a menu button that toggles Blizzard's micro menu
- Flat TokyoNight **all-in-one bag window** (including Reagent Bag) with search, sort, sell junk, item drag-and-drop and quality borders
- Compact **XP / Reputation / Honor bar** under the minimap (rested XP while leveling; automatically switches to watched Reputation or Honor at max level)
- Item level and auto gear comparison on tooltips; short chat channel tags (`[G]`, `[P]`, `[2. Trade]`) and timestamps
- Auto-sell greys (including Reagent Bag), auto-repair (guild bank first), fast loot, AFK screen

---

## Installation

1. Download `TokyoNightUI-vX.X.X.zip` from [Releases](https://github.com/terryhh/TokyoNightUI/releases) or [CurseForge](https://www.curseforge.com/wow/addons/tokyonightui).
2. Extract the **`TokyoNightUI`** folder into your WoW: Forever AddOns folder:
   - **macOS:** `/Applications/World of Warcraft/_forever_/Interface/AddOns/`
   - **Windows:** `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
3. **Restart the game** (a `/reload` won't load the bundled font the first time).

### First-time setup (Edit Mode)

- **Quick layout preset:** run `/tnui layout` (or click **edit mode** in `/tnui`) to copy the bundled TokyoNightUI Edit Mode preset, then paste it into **Esc → Edit Mode → Layout → Import**.
- **Party Frames:** tick **Use Raid-Style Party Frames**. TokyoNightUI restyles that version in Moon class colours.
- Or place your **Action Bars**, **Unit Frames**, **Cast Bar**, **Cooldown Manager**, **Swing Timers** and **Buffs/Debuffs** wherever you like in Blizzard's Edit Mode.

---

## Moving things

Open **Edit Mode** (Esc → Edit Mode). Blizzard's native frames move and resize normally, and TokyoNightUI's own elements (statusline, dock, minimap XP bar) show blue drag boxes (8px grid snap) right alongside them. Closing Edit Mode locks everything. `/tnui reset` restores saved TokyoNightUI positions.

---

## Slash commands

| Command | What it does |
| :--- | :--- |
| `/tnui` | Opens the Control Center (theme and module toggles) |
| `/tnui unlock` | Shows the TokyoNightUI move boxes without opening Edit Mode; run again to lock |
| `/tnui bags` | Toggles the bag window |
| `/tnui layout` | Opens the Edit Mode layout copy/export modal |
| `/tnui reset` | Restores saved TokyoNightUI positions and reloads |
| `/tnui inspect` | Prints the frame under your mouse (handy for bug reports) |
| `/tnui version` | Prints the installed version |

---

## Compatibility

Built exclusively for **World of Warcraft: Forever** (`Interface: 16001`). Because TokyoNightUI restyles Blizzard's native frames in place rather than replacing them, Edit Mode, combat auras, and drag-and-drop work natively. If another addon replaces the same frames, turn off the matching module in `/tnui` or the other addon.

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
