# TokyoNightUI

**The TokyoNight Moon look of your terminal and neovim, in World of Warcraft: Forever.**

Flat tiles with 1px borders, JetBrains Mono everywhere, a lualine-style statusline, and a calm Moon palette. TokyoNightUI is lightweight and built for dungeons and battlegrounds. It restyles Blizzard's own frames wherever it can, so what you rely on in combat stays live and accurate, and you can move every element in Edit Mode.

---

## Look

- **TokyoNight Moon** theme by default, matching folke/tokyonight.nvim (Storm, Obsidian and Daybreak also included), with a live **panel opacity** slider (default 70% dark glass) in `/tnui`
- **JetBrains Mono** throughout: frames, chat, tooltips and timers
- Class and power colours from the Moon palette
- **Statusline** at the top: zone (green friendly, red hostile, yellow contested, teal sanctuary), coordinates, FPS, latency and gold

## Blizzard frames, restyled (native Edit Mode & always live in combat)

- **Action bars, pet, stance, bag bar and micro menu:** flat Moon slots, square icons, compact mono keybinds, gryphons and slot dividers stripped — positioned, sized and dragged natively in Edit Mode, with optional out-of-combat fade across all bars, cooldowns and totems
- **Player, target, focus, pet and target-of-target frames:** native Blizzard unit frames restyled in TokyoNight Moon, keeping live combat buffs/debuffs, cast bars, class resources and Edit Mode intact
- **Cast bars:** native Blizzard cast bars restyled flat in TokyoNight Moon
- **Party and raid frames:** flat Moon class & power fills, crisp 1px borders, mono names and monochrome role icons — debuffs, dispels, absorbs, heal prediction, private auras, range and aggro all stay live
- **Buffs and debuffs:** native frames tucked top centre under the statusline (until you move them in Edit Mode), always live in combat
- **Swing timers & Cooldown Manager:** slim 15px flat Moon swing timer bars (main hand / off hand / ranged) and square Moon cooldown icons
- **Tooltips, chat, nameplates and minimap:** flat TokyoNight nameplates with subtle cyan target borders and enlarged (`1.25x`) high-contrast mob debuff timers, channel-colored chat edit box, optional idle chat fade, and a clean square minimap with top-left mono clock and hover-faded buttons
- **LibSharedMedia-3.0 support:** registers `TokyoNight Mono` and `TokyoNight Flat` automatically for Details!, BigWigs, Questie and other addons

## Quality of life

- Compact **dock** at the bottom right: bag button (free slots) and a menu button that toggles Blizzard's micro menu
- Flat TokyoNight **all-in-one bag window** (including Reagent Bag) with search, sort, sell junk and drag-and-drop
- Compact **XP / Reputation / Honor bar** under the minimap (rested XP while leveling, watched Reputation or Honor at max level)
- Item level and automatic gear comparison on tooltips
- Short chat channel tags (**[G]**, **[P]**, **[2. Trade]**) and timestamps
- Auto-sell greys (including Reagent Bag), auto-repair (guild bank first), fast loot, AFK screen

---

## Getting started

1. Install, then **restart the game** so the bundled JetBrains Mono font loads.
2. Run **`/tnui layout`** (or click **edit mode** in `/tnui`) to copy the bundled Edit Mode preset, then import it under **Esc → Edit Mode → Layout → Import** — or arrange frames however you like.
3. In **Edit Mode**, open Party Frames and tick **Use Raid-Style Party Frames**.

**Moving things:** open Edit Mode. All Blizzard elements move and scale natively, and TokyoNightUI's own elements (statusline, dock, minimap XP bar) show blue drag boxes (8px grid snap) alongside them. `/tnui reset` restores saved TokyoNightUI positions.

| Command | What it does |
| :--- | :--- |
| `/tnui` | Control Center (theme and module toggles) |
| `/tnui unlock` | Toggle TokyoNightUI move boxes without opening Edit Mode |
| `/tnui bags` | Toggle the bag window |
| `/tnui layout` | Copy or export an Edit Mode layout string |
| `/tnui reset` | Restore saved TokyoNightUI positions |
| `/tnui inspect` | Name the frame under your mouse (for bug reports) |
| `/tnui version` | Show the installed version |

---

## Compatibility

Built exclusively for **World of Warcraft: Forever** (Interface 16001). Because TokyoNightUI restyles Blizzard's native frames in place, Edit Mode, live combat auras, and drag-and-drop work natively. If another addon replaces the same frames, turn off the matching module in `/tnui` or the other addon.

## Feedback & source

Open source under the **MIT License**: [github.com/terryhh/TokyoNightUI](https://github.com/terryhh/TokyoNightUI). When reporting a bug, include your version (`/tnui version`) and any error text.
