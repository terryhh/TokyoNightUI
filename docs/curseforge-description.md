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

### Edit Mode layout string

Prefer to copy it from here? Select the whole line below, copy it, then paste it into **Esc → Edit Mode → Layout → Import** (it's the same preset `/tnui layout` gives you):

```
5 0 59 0 0 1 8 6 MicroMenuContainer -4.5 -4.0 -1 ##$$%/&('%)#+#,$ 0 1 1 7 7 UIParent 0.0 0.0 -1 ##$$%/&('%(#,$ 0 2 0 0 2 MultiBarBottomLeft 4.0 0.0 -1 ##$$%/&('%(#,$ 0 3 1 5 5 UIParent -5.0 -77.0 -1 #$$$%/&('%(#,$ 0 4 1 5 5 UIParent -5.0 -77.0 -1 #$$$%/&('%(#,$ 0 5 1 1 4 UIParent 0.0 0.0 -1 ##$$%/&('%(#,$ 0 6 1 1 4 UIParent 0.0 -50.0 -1 ##$$%/&('%(#,$ 0 7 1 1 4 UIParent 0.0 -100.0 -1 ##$$%/&('%(#,$ 0 10 1 7 7 UIParent 0.0 -4.0 -1 ##$$&('% 0 11 0 7 1 MultiBarBottomLeft 24.1 4.0 -1 ##$$&('%,# 0 12 1 7 7 UIParent 0.0 -4.0 -1 ##$$&('% 1 -1 1 4 4 UIParent 0.0 0.0 -1 ##$#%# 2 -1 1 2 2 UIParent 0.0 0.0 -1 ##$#%(&( 3 0 1 8 7 UIParent -300.0 250.0 -1 $#3# 3 1 1 6 7 UIParent 300.0 250.0 -1 %#3# 3 2 1 6 7 UIParent 520.0 265.0 -1 %#&#3# 3 3 1 0 2 CompactRaidFrameManager 0.0 -7.0 -1 '#(#)#-=.+/#1$3#5#6(7-7$8(9( 3 4 1 0 2 CompactRaidFrameManager 0.0 -5.0 -1 ,#-=.+/#0#1#2(3#5#6(7-7$8(9( 3 5 1 5 5 UIParent 0.0 0.0 -1 &#*$3# 3 6 1 5 5 UIParent 0.0 0.0 -1 -=.+/#4$5#6(7-7$8(9( 3 7 1 4 4 UIParent 0.0 0.0 -1 3# 4 -1 1 7 7 UIParent 0.0 -4.0 -1 # 5 -1 1 7 7 UIParent 0.0 -4.0 -1 # 6 0 1 2 2 UIParent -255.0 -10.0 -1 ##$#%#&.(()( 6 1 1 2 2 UIParent -270.0 -155.0 -1 ##$#%#'+(()(-$ 6 2 1 1 1 UIParent 0.0 -25.0 -1 ##$#%$&.(()(+#,-,$ 7 -1 1 7 7 UIParent 0.0 -4.0 -1 # 8 -1 0 7 7 UIParent -668.1 34.0 -1 #'$L%%&' 9 -1 0 3 3 UIParent 24.6 -253.4 -1 # 10 -1 1 0 0 UIParent 16.0 -116.0 -1 # 11 -1 1 8 8 UIParent -9.0 85.0 -1 # 12 -1 1 2 2 UIParent -110.0 -275.0 -1 #K$#%# 13 -1 1 7 7 UIParent 116.5 6.0 -1 ##$#%) 14 -1 1 6 8 MicroMenuContainer 7.0 -4.0 -1 ##$#%( 15 0 1 7 7 UIParent 0.0 0.0 -1 &- 15 1 1 7 7 UIParent 0.0 17.0 -1 &- 16 -1 1 5 5 UIParent 0.0 0.0 -1 #( 17 -1 1 1 1 UIParent 0.0 -100.0 -1 ## 18 -1 1 5 5 UIParent 0.0 0.0 -1 #- 19 -1 1 7 7 UIParent 0.0 0.0 -1 ## 20 0 0 4 4 UIParent 300.0 -438.9 -1 ##$/%$&$'%(-($)#+$,$-$ 20 1 0 4 4 UIParent 0.0 -442.7 -1 ##$*%$&('%(-($)#+$,$-$ 20 2 1 7 7 UIParent 0.0 370.0 -1 ##$$%$&('((-($)#+#,$-$ 20 3 1 7 7 UIParent 420.0 430.0 -1 #$$$%#&('((-($)#*#+$,$-$.-.$ 21 -1 1 7 7 UIParent -410.0 380.0 -1 ##%#&#'((()#*-*$+#,&-#.#/(0#1# 22 0 1 8 7 UIParent -457.0 336.0 -1 #$$$%#&('((#)U*$+%,$-#.#/U0% 22 1 1 1 1 UIParent 0.0 -40.0 -1 &('()U*#+% 22 2 1 1 1 UIParent 0.0 -90.0 -1 &('()U*#+% 22 3 1 1 1 UIParent 0.0 -130.0 -1 &('()U*#+% 23 -1 1 0 0 UIParent 0.0 0.0 -1 ##$#%$&7&%'7(%)U+$,$-$.(/U 24 -1 1 1 1 UIParent 0.0 -182.0 -1 # 25 -1 1 5 7 UIParent -28.0 128.0 -1 # 26 0 1 5 3 MainActionBar 30.0 5.0 -1 #$ 26 1 1 3 5 BagsBar -30.0 5.0 -1 #$ 27 -1 1 4 4 Minimap -68.0 -68.0 -1 #- 28 -1 1 4 4 UIParent 0.0 0.0 -1 #( 29 0 0 0 6 SwingTimerRangedFrame 0.0 -4.0 -1 #($U%$&D&%'2($)$ 29 1 0 0 6 SwingTimerMainHandFrame 0.0 -4.0 -1 #($U%$&D&%'2($)$ 29 2 0 4 4 UIParent 0.0 -238.1 -1 #($U%$&D&%'2($)$
```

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
