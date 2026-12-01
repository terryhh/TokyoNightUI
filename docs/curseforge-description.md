# TokyoNightUI

**The TokyoNight Moon look of your terminal and neovim, in World of Warcraft: Forever.**

Flat tiles with 1px borders, JetBrains Mono everywhere, a lualine-style statusline, and a calm Moon palette. TokyoNightUI is lightweight and built for dungeons and battlegrounds. It restyles Blizzard's own frames wherever it can, so what you rely on in combat stays live and accurate, and you can move every element in Edit Mode.

---

## Look

- **TokyoNight Moon** theme by default, matching folke/tokyonight.nvim (Storm, Obsidian and Daybreak also included)
- **JetBrains Mono** throughout: frames, chat, tooltips and timers
- Class and power colours from the Moon palette
- **Statusline** at the top: zone (green friendly, red hostile, yellow contested, teal sanctuary), coordinates, FPS, latency and gold

## Layout

The default layout, which you can change freely in Edit Mode:

- Two **3×12 action bar sets** side by side at the bottom: bars 1–3 on the left, bars 4–6 on the right. Keybinds and paging are unchanged.
- **Player and target frames** above them, lined up with the bar sets, with pet and target-of-target rows, plus a **focus frame**
- **Cast bars** between the player and target frames, with the target's on top so interrupts are easy to spot
- **Your buffs and debuffs** top centre, larger than default
- **Shift+click** any unit frame to set focus

## Blizzard frames, restyled (always live in combat)

- **Party and raid frames:** debuffs, dispels, absorbs, heal prediction, private auras, range, role and aggro all stay live
- **Cooldown Manager**, **swing timers**, **pet and stance bars**, **action buttons**, **tooltips**, **chat**, **nameplates** and the **minimap header**

## Quality of life

- **Dock** with a bag button (free slots) and the game menu
- Bag window with search, sort, sell junk and your equipped bags
- Item level and automatic gear comparison on tooltips
- Short chat channel tags (**[G]**, **[P]**, **[2. Trade]**) and timestamps
- Auto-sell greys, auto-repair (guild bank first), fast loot, XP bar under the minimap

---

## Getting started

1. Install, then **restart the game** so the bundled font loads.
2. In **Edit Mode**, open Party Frames and tick **Use Raid-Style Party Frames**.
3. Place the Cooldown Manager, Swing Timer and Pet Bar where you like.

**Moving things:** open Edit Mode. Every TokyoNightUI element shows a blue box next to Blizzard's, snapping to an 8px grid. `/tnui reset` returns to the default layout.

| Command | What it does |
| :--- | :--- |
| `/tnui` | Control Center (theme and module toggles) |
| `/tnui unlock` | Move boxes without opening Edit Mode |
| `/tnui reset` | Restore the default layout |
| `/tnui inspect` | Name the frame under your mouse (for bug reports) |
| `/tnui version` | Show the installed version |

---

## Compatibility

Built for **World of Warcraft: Forever** (Interface 16001). If another addon replaces the same frames (action bars, unit frames, bags), turn off the matching module in `/tnui`, or turn off the other addon.

## Feedback & source

Open source under the **MIT License**: [github.com/terryhh/TokyoNightUI](https://github.com/terryhh/TokyoNightUI). When reporting a bug, include your version (`/tnui version`) and any error text.
