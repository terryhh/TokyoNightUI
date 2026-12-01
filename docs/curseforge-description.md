# TokyoNightUI

**A clean, dark UI overhaul for World of Warcraft: Forever, built around the TokyoNight Storm colour palette.**

TokyoNightUI replaces the cluttered default interface with flat glass panels, 1px borders and soft blue, purple and cyan accents. It keeps everything you need in combat near the centre of the screen. It's a single addon with no libraries or dependencies, and every module can be turned off.

---

## Features

### Unit Frames
- Flat, class-coloured **Player, Target, Target-of-Target and Pet** frames
- Health and power text, elite/rare/boss markers, and a "DEAD" state
- Target cast bar shows whether a cast can be interrupted
- Built on secure templates, so clicking to target and right-click menus work in combat

### Party & Raid Grid
- Detailed **5-man party frames** with power bars and tank/healer badges
- Switches automatically to a compact **5×8 raid/battleground grid** for 10, 25 and 40 players
- Dims members who are out of range, and greys out dead or offline players

### Centralized Auras
- **Your buffs** sit right above your player frame instead of in the far top-right corner
- **Target debuffs** sit above the target frame, with **your own debuffs first** and highlighted
- Debuff borders are colour-coded by dispel type: Magic, Curse, Disease and Poison
- Right-click a buff to cancel it

### All-in-One Bag
- One window for all your bags, with **item-quality borders**
- **Live search** that dims items that don't match
- **Sort** and **Sell Junk** buttons, free-slot counter and gold display

### Combat HUD
- Centred **player cast bar** that tracks spell pushback, with channels shown in a separate colour
- **Swing timer** for melee auto-attacks and ranged shots
- **Cooldown tracker** showing your active action-bar cooldowns
- Top **info strip** with FPS, latency, gold and map coordinates

### Chat
- Floating glass chat frame with a styled edit box
- Short channel tags: **[G]**, **[P]**, **[R]**, **[2. Trade]**, **[1. Gen]**
- Optional timestamps, class-coloured names, and mouse-wheel scrolling (Shift to jump to top or bottom)

### Tooltips
- Themed tooltips with class colours, highlighted guild names, and a **Targeting: YOU** warning
- **Item level** on every item, with border colour matching item quality
- **Automatic gear comparison**, no need to hold Shift

### Quality of Life
- Automatically sells grey junk at vendors
- Automatically repairs, using guild bank funds first when available
- Faster auto-looting
- Square minimap with an XP bar
- Cinematic AFK screen

---

## Themes

Pick from three built-in themes in the Control Center:

- **TokyoNight Storm** (default)
- **Obsidian Glass**: cool, high-contrast black and cyan
- **Warm Daybreak**: soft browns and amber

---

## Moving Frames

Type **/tnui unlock** to show a drag handle on every frame. Frames snap to an **8px grid** so everything lines up. Type **/tnui unlock** again to lock and save. Frames that are normally hidden, such as the target, pet and cast bar, appear while unlocked so you can place them.

---

## Slash Commands

| Command | What it does |
| :--- | :--- |
| `/tnui` | Opens the Control Center (themes and module toggles) |
| `/tnui unlock` | Unlock or lock frames for moving |
| `/tnui test` | Preview the cast bar to help position it |
| `/tnui bags` | Toggle the all-in-one bag |
| `/tnui version` | Show the installed version |
| `/tnui reset` | Reset all frame positions and reload |

Theme changes and turning modules on or off take effect after **Reload UI**. There's a button for it in the Control Center.

---

## Compatibility

- Built for **World of Warcraft: Forever** (client 1.60.1, Interface 16001).
- TokyoNightUI replaces the default unit frames, bags, buff bar, party frames and cast bar. If you use other addons that replace the same things, turn off the matching TokyoNightUI module in `/tnui`, or turn off the other addon, so they don't overlap.

---

## Feedback & Source

TokyoNightUI is open source under the **MIT License**.

- Source code and bug reports: [github.com/terryhh/TokyoNightUI](https://github.com/terryhh/TokyoNightUI)

When reporting a bug, please include your version (`/tnui version`) and any Lua error text.
