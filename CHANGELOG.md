# Changelog

## v2.7.0

### Changed
- **Blizzard Tracked Buffs enabled & restyled:** Stopped hiding `BuffIconCooldownViewer` and `BuffBarCooldownViewer` so Blizzard's Tracked Buffs work natively wherever placed in Edit Mode, restyled with cropped square icons, flat bar fills, pure C-anchored 1px Moon borders, JetBrains Mono timers, and optional out-of-combat fade.
- **Native top-right Buffs & Debuffs:** Stopped overriding `BuffFrame` / `DebuffFrame` to top-center so Edit Mode owns their position natively (top-right by default next to the minimap) while keeping all aura icons themed in TokyoNight Moon.
- **Circular Moon-tinted minimap & rim clock:** Kept Blizzard's native circular minimap (with a Moon-tinted bezel) so ring-anchored icons like the Dungeon Finder eye and day/night button align properly; pulled the circle up into the hidden header space, tucked Tracking, Addon Compartment (`3`), and Calendar onto the top corners, and centered a compact `44x15` JetBrains Mono clock on the 6-o'clock rim (with hover tooltip for Zone, FPS, Latency, and Gold).
- **Opt-in top statusline:** Made the top-center `TokyoNightInfoPill` statusline opt-in via the **top statusline** toggle in `/tnui` (`showStatusline`, off by default) and removed its duplicate coordinates segment.
- **Class palette polish:** Softened Paladin `pink` from neon `#ff007c` to calm dusty rose (`#e08cba` Storm / `#eb94c2` Moon) and deepened Shaman `blue1` from cyan-teal to unmistakable royal cobalt blue (`#3875e0` Storm / `#3d7deb` Moon) so Shamans no longer look like Mages in party/raid frames.

## v2.6.1

### Added
- **Combat-safe all-in-one bags (#3):** `TokyoNightBagWindow` (`SecureHandlerBaseTemplate`) can now be opened and closed during combat lockdown via your bag keybinds (`OPENALLBAGS` / `TOGGLEBACKPACK` routed through `SetOverrideBindingClick`), the bag window `x` close button, or the dock bag button — all backed by `SecureHandlerClickTemplate` with pre-built `SecureActionButtonTemplate` bag slots.

### Changed
- **WoW: Forever (`12.x`) only audit:** Removed remaining pre-12.x fallbacks and cross-version guards across all modules (`MICRO_BUTTONS`, `GetZonePVPInfo` -> `C_PvP.GetZonePVPInfo`, `MinimapZoneTextButton`, pre-10.0 unit frame globals, and redundant `C_*` / `EventRegistry` / `TooltipDataProcessor` existence checks).

### Fixed
- Fixed a Lua error in the minimap XP/rep bar (`HUD.lua`: `IsPlayerAtEffectiveMaxLevel` is absent on WoW: Forever; max-level detection now uses `GetMaxPlayerLevel` / `GetMaxLevelForPlayerExpansion`).
- Guarded tooltip target info (`UnitIsUnit` / `UnitName`), `UnitIsAFK`, minimap button scans, and swing timer / aura frame dimensions against 12.x secret values (`ns:IsSecret`), and guarded bag window dragging and Blizzard bag hiding against `InCombatLockdown()`.

## v2.5.1

### Fixed
- Hovering over sellable bag items with a vendor window open now displays the merchant sell cursor (`C_Container.ShowContainerSellCursor`), while preserving the repair anvil cursor in repair mode, showing the inspect cursor for Ctrl-hover / readable items, and immediately clearing the tooltip and cursor when a hovered slot is sold or moved.

## v2.5.0

### Added
- **Live panel opacity slider** in `/tnui` (`40%`–`100%`, defaults to `70%` dark glass) updating chat, bags, tooltips, statusline, XP/rep bar, dock, minimap clock and `/tnui` live without reloading.
- **Bundled Edit Mode layout preset & export modal** (`/tnui layout` or the **edit mode** button in `/tnui`) with scrollable copy box to import the TokyoNightUI layout or export your own.
- **`LibSharedMedia-3.0` support** (`OptionalDeps`): automatically registers `TokyoNight Mono` and `TokyoNight Flat` so Questie, Details!, BigWigs, Plater and other addons can match TokyoNightUI.
- **Clean minimap corner** (`clean minimap header` and `fade minimap buttons` toggles, both on by default): hides the duplicate gold Blizzard zone header, strips the circular compass/blob ring, tucks a compact mono clock above the top-left of the minimap, and fades Blizzard & addon circular buttons until hovered.
- **Max-level XP → Reputation / Honor bar:** at max level, the minimap XP strip automatically switches to your watched Reputation (teal) or Honor (coral) with hover tooltips.
- **Chat polish:** channel-colored 1px edit box border (green Guild, blue Party, purple Whisper, red Yell, amber Emote, orange Raid, cyan Instance/BN Whisper) and an opt-in **fade idle chat box** toggle (off by default, 2.5s grace delay).

### Changed
- **Party & raid frames:** restyled in the exact TokyoNight Moon class & power palette (matching Player/Target frames) over a dark depleted background, crisp non-outlined `10px` JetBrains Mono names, monochrome role icons, pure C-anchored 1px hairline borders (cyan on current target, red on aggro), cropped aura icons, and hidden yellow `Party` header.
- **Out-of-combat fade** (opt-in, off by default): now covers **all** action bars (Bars 1–8, pet, stance), Cooldown Manager viewers, swing timers and totem bars, snapping back to 100% on combat, target, mouseover or Edit Mode.
- **Nameplates & mob debuffs:** pure C-anchored 1px borders (zero `BackdropTemplate` secret-size errors), softened fills (`0.76` alpha over Moon navy) preserving live threat/aggro colors, subtle cyan target highlight, muted level pill with mono numbers, untouched raid target markers (Skull/Cross/Moon) & native 3D-friendly name font, and enlarged (`1.25x`) square-cropped nameplate debuff icons with crisp `12px` gold-white JetBrains Mono countdowns.
- **Target frame debuffs:** boosted aura countdown timers to `12px` bright gold-white JetBrains Mono with darker cooldown swipes and crisp 1px debuff borders (pure C-textures, zero `BackdropTemplate`).
- **WoW: Forever only cleanup:** removed remaining legacy pre-12.x fallbacks (`MainMenuBar`, `CastingBarFrame`, `PetActionBarFrame`, `StanceBarFrame`, `MultiCastActionBarFrame`, `SortBags`, `GetWatchedFactionInfo`, `GetMouseFocus`, `WorldMapTooltip`, legacy minimap globals).
- **Swing timers:** bumped default slim bar size from `12px` / `10px` font to `15px` / `12px` JetBrains Mono (`210px` max width) for crisp readability at `100%` Edit Mode scale.
- **Chat readability:** numbered channels (`CHANNEL1..10`, e.g. Trade) now use crisp Moon foreground text instead of dusty mauve, active/inactive chat tabs stay legible via `FCFTab_UpdateColors`, and timestamps are slightly brighter.

### Fixed
- Right-clicking consumables/items (e.g. drinking water) in the TokyoNight all-in-one bag window no longer triggers `ADDON_ACTION_FORBIDDEN` or fails silently under `ActionButtonUseKeyDown`: bag slots now use pure `SecureActionButtonTemplate` (`useOnKeyDown = false`, `type2 = "item"`, `item2 = bag .. " " .. slot`) with `PreClick`/`PostClick` handoff for selling/mailing/trading/banking, item cooldown sweeps, Shift-click stack splitting, drag-and-drop, and `UpdateTooltip` hover tooltips.
- Opening the bag window no longer captures keyboard movement (`WASD`): `ns:CloseOnEscape` now uses a separate non-protected listener frame with `SetPropagateKeyboardInput(true)` that disables itself during combat lockdown.
- Raid target icons (Skull, etc.) on nameplates are no longer tinted dark by the level-pill styling pass.

## v2.4.2

### Fixed
- Target-of-target (and focus-of-target) resource bars no longer flicker: cached the flat texture's FileDataID so `SetStatusBarTexture` isn't re-called on every poll, added taint-safe `hooksecurefunc` post-hooks on `UnitFrameManaBar_UpdateType`, `SetStatusBarAtlas`, and `TargetFrameToT`/`FocusFrameToT:Update` so flat styling reapplies on the same frame, skipped recoloring when `UnitPowerType` is `nil` or secret, and listened for `UNIT_TARGET`.
- Forbidden friendly nameplates in dungeons no longer trigger Lua errors: `Nameplates.lua` now checks `IsForbidden()` on the nameplate, `UnitFrame`, `healthBar`, and `castBar` before touching them, tracks styled plates in a local weak table instead of writing into Blizzard's frames, and wraps nameplate styling in `pcall`.

## v2.4.1

### Fixed
- Right-clicking / using items in the TokyoNight all-in-one bag window no longer triggers a blocked-action taint error (`UseContainerItem()` blocked via tainted `bagID`): stopped calling `SetBagID` / writing `btn.bagID` so `ContainerFrameItemButtonMixin:GetBagID()` falls back cleanly to the parent frame's C-side `GetID()`.
- Rogue and Warrior health bar colours now match their expected WoW class hues in the TokyoNight palette: added soft pastel `yellow` for Rogue (leaving Energy on warmer `amber`), added `tan` for Warrior (instead of red), and switched `BarColor` from blending toward navy to gentle luminance dimming so warm class colours no longer turn brown.

### Changed
- Action bar cooldown timers (including lazily-created item/trinket cooldowns) are now much easier to read: bumped from `11px` to `16px` JetBrains Mono with outline, black drop shadow, bright gold-white text, and a darker cooldown swipe.

## v2.4.0

### Fixed
- Items can now be dragged around inside the TokyoNight all-in-one bag window (removed `BackdropTemplate` from `ContainerFrameItemButtonTemplate` so `OnLoad` registers drag/clicks, added `GetBagID`/`SetBagID`, and desaturated locked slots while dragging).
- Clicking **Sort** in the bag window no longer causes severe lag: `ITEM_LOCK_CHANGED` updates only the single affected slot, bag refreshes coalesce to once per frame, and unchanged slot buttons skip `Hide`/`SetParent`/`SetPoint` layout thrashing.
- Gold slot dividers on Bar 1 (`MainActionBar` divider pools) are now hidden cleanly alongside the rest of Blizzard's bar chrome, including after layout updates.
- `DebuffFrame` no longer floats down toward the centre of the screen: it now positions directly beneath the actual visible buff icons instead of `BuffFrame`'s full multi-row Edit Mode box height.
- Target and Focus name bars no longer overflow past the left edge of the unit frame.

### Changed
- **WoW: Forever only — native Blizzard frames restyled in place:** removed all legacy Classic 1.x fallback code (`Auras.lua`, `Cooldowns.lua`, custom unit frames, custom cast bar, and action bar reparenting). Action bars, unit frames, cast bars, party/raid frames, buffs/debuffs, swing timers, Cooldown Manager, chat, tooltips, nameplates and minimap are all restyled in place so Edit Mode owns layout natively and combat data stays live. Kept the compact minimap XP bar (with rested XP), bottom-right bag/menu dock, and flat TokyoNight all-in-one bag window (with Reagent Bag support and flat Moon buttons).
- **Cleaner default hiding:** Blizzard's bag bar, micro menu, full-width XP/status tracking bars (`MainStatusTrackingBarContainer` & `SecondaryStatusTrackingBarContainer`), and chat corner buttons (`ChatFrameMenuButton`, `ChatFrameChannelButton`, `QuickJoinToastButton`) stay hidden by default while remaining visible and untainted in Edit Mode (toggle bags & menu bar in `/tnui`).
- **Slimmed & reskinned swing timers:** Blizzard's main hand, off hand and ranged swing timer bars are stripped of bulky chrome, slimmed to 12px with a 1px Moon border, colour-coded (blue / purple / cyan), and styled in JetBrains Mono while remaining Edit Mode frames.
- **Richer TokyoNight Moon palette:** deepened the Moon navy/indigo panel and border colours (and raised chat backdrop opacity) so action bars and chat read unmistakably Moon blue over world lighting.
- **Action bar & QoL polish:** widened and abbreviated hotkey labels (`S-`, `C-`, `A-`, `M4`, `N1`, etc.), styled action button cooldown timers in JetBrains Mono, included the Reagent Bag (bag 5) in auto-sell junk, defaulted side-bar combat fade off (opt-in in `/tnui`), and skipped mouseover polling when combat fade is off.

## v2.3.1

### Fixed
- Target and focus cast bars were hidden on modern (12.x) clients because enemy cast timings and interruptibility are secret values. They now animate natively via `UnitCastingDuration` / `UnitChannelDuration` and `StatusBar:SetTimerDuration`, format countdown text safely, evaluate secret interruptible states through `C_CurveUtil.EvaluateColorFromBoolean`, and listen for spell pushback, interruptible state changes, and empowered casts.
- Long spell names on target and focus cast bars now clip cleanly before the remaining time text.

### Changed
- `/tnui test` (and the **test cast bar** button) now previews both the player and target cast bars together.

## v2.3.0

### Fixed
- "Auras cannot be accessed when secret" errors in combat. The modern client blocks addon access to auras during combat, so on WoW: Forever TokyoNightUI now leaves Blizzard's live buff/debuff frame on (place it with Edit Mode) and its own aura rows are off by default. If re-enabled, they keep their last known state in combat instead of erroring.
- Action button cooldowns errored when entering combat ("Secret values are only allowed during untainted execution"). TokyoNightUI no longer calls Blizzard's own button code; bar 1 paging is left to Blizzard.
- Remaining Edit Mode taint: TokyoNightUI no longer hooks scripts on Blizzard frames (tooltips, Edit Mode, chat, bag slots, minimap).
- Edit Mode threw errors ("secret value ... tainted by TokyoNightUI", micro menu and status bar errors). TokyoNightUI windows no longer use Blizzard's Esc list, and Blizzard's Edit Mode frames are no longer moved.
- The bag window opened and closed in the same frame when pressing B (bag sound, no window).
- **WoW: Forever runs on the modern (12.x) client**; the addon was written against the 1.x API:
  - "Blocked from an action only available to the Blizzard UI" on load: Blizzard frames are now hidden by reparenting instead of overriding their scripts, and the combat-log swing timer is disabled on modern clients.
  - Health values were blank: combat numbers that the client hides from addons ("secret values") are now passed to the client to format instead of erroring.
  - Tooltip styling and unit/item hooks use the modern NineSlice and TooltipDataProcessor APIs.
  - Auras use `C_UnitAuras`; cooldowns use `C_ActionBar`; item info uses `C_Item`.
  - Blizzard's modern party frames, debuff frame, combined bag and cast bar are hidden properly.
  - Nameplate names no longer get an oversized font.
- Right-click-to-cancel on buffs was removed; cancelling auras is restricted to Blizzard code and caused the blocked-action popup.
- Flat textures and status bars rendered blank: media paths used single backslashes, which Lua strips.
- Frame backdrops (tooltips, action buttons) didn't resize with their frame.
- Aura rows, raid grid, cast bar, cooldown tracker and info strip couldn't be dragged in unlock mode; hidden frames (target, pet, cast bar) are now shown while unlocked.
- Combat fade could trigger "Interface action failed" on action bars; fading now only changes alpha.
- Chat channel shortening (`[G]`, `[P]`, `[2. Trade]`…) never applied; it now rewrites the formatted line. Temporary whisper windows are styled too.
- Right-click menus (set focus, whisper, inspect…) didn't open on unit, party or raid frames.
- Target-of-target health never updated.
- Item-quality tooltip borders were overwritten by the default border.
- Cast bar now follows spell pushback; Blizzard's player cast bar no longer shows underneath.
- Ranged swing timer used melee attack speed.
- Auto-repair reported a repair even when you couldn't afford it.

### Added
- **TokyoNight Moon** theme (the default), matching folke/tokyonight.nvim Moon. Storm, Obsidian and Daybreak remain in `/tnui`.
- **JetBrains Mono** font across TokyoNightUI frames, chat and tooltips (bundled, SIL OFL). Toggle in `/tnui`.
- **TokyoNight class and power colours** on TokyoNightUI frames (e.g. Hunter green, Mage cyan, mana blue). Toggle in `/tnui`.
- **Statusline** at the top in a lualine style: zone (coloured by PvP status: green friendly, red hostile, yellow contested, teal sanctuary), coordinates, FPS, latency (colour-coded) and gold.
- **Dock** at the bottom right: bag button with free-slot count, and a menu button that shows/hides Blizzard's menu bar (place it with Edit Mode). Equipped bag slots moved into the bag window header; clicking one highlights that bag's items.
- Bars 7–8, if enabled, sit as 3×4 wings outside the two sets.
- Minimap: flat themed header, mouse-wheel zoom.
- **Compact action bars**: two 3×12 sets side by side at the bottom centre (bars 1–3 left, bars 4–6 right, bar 1 and bar 4 at the bottom) (toggle in `/tnui`; drag with `/tnui unlock`). Keybinds, stance/vehicle paging and Shift+number paging still work.
- **Side bars, pet and stance bars, bags and menu**: bars 4–5 (plus 6–8 if enabled) form a gap-free column block at the right edge; pet and stance bars sit as compact rows on top of the main block (pet only when you have one); bag slots and the micro menu form one strip at the bottom right. Side bars fade out of combat and reappear on mouseover; the bags/menu strip stays visible.
- **Focus frame** with its own cast bar. **Shift+click** any TokyoNightUI unit, party or raid frame to set focus.
- **Party and raid frames are now Blizzard's raid-style frames, restyled** (flat Moon fills, 1px borders, mono names) instead of TokyoNightUI's own. They keep everything Blizzard tracks live in combat: debuffs, dispel highlights, absorbs, heal prediction, private auras, range, role and aggro. Use Edit Mode → Party Frames → "Use Raid-Style Party Frames".

- **Blizzard's live combat frames, arranged and themed** (WoW: Forever): the Cooldown Manager's essential and utility rows (icons scaled to the action button size) stack in the centre column (the Tracked Buffs rows are hidden, since buffs show top centre), scaled to fit without overlapping; your buffs (larger) and the debuffs on you sit top centre under the statusline instead of the top-right corner. Their icons get the Moon style (cropped, 1px border, mono timers) and the swing timers become flat Moon bars with readable mono text (place and size them in Edit Mode). They stay Blizzard's frames, so they're always accurate in combat. Toggle "arrange cooldowns & buffs" in `/tnui`.

- **Edit Mode moves TokyoNightUI too**: opening Blizzard's Edit Mode shows a drag box on every TokyoNightUI element (unit frames, bar sets, cast bars, statusline, dock, XP bar…), with 8px snapping; closing it locks them. Positions are saved per character; `/tnui reset` restores the defaults. `/tnui unlock` still works on its own.
- Your buffs/debuffs are placed top centre only while they're at Blizzard's default spot; once you move them in Edit Mode, they're left where you put them.

### Changed
- New default layout on one grid: the player stack (frame, pet, buffs) and target stack (frame, target-of-target, debuffs) mirror each other and line up with the outer edges of the action bar cluster; the centre gap holds Blizzard's Cooldown Manager with the target cast bar (for interrupts) and player cast bar above it. Positions derive from the bar button size, so the layout stays aligned. Run `/tnui reset` to apply it if you moved frames before.
- Unit text is larger and white with a thin outline, and health fills are slightly dimmed, so names and values are easy to read.
- Aura timers sit under each icon instead of over its art; icons are slightly larger.
- Elite/rare/boss markers prefix the name instead of overlapping it.
- The centre cooldown tracker is off by default on modern clients, where Blizzard's Cooldown Manager does the same job.
- Target cast bar is taller with larger text.
- Flat bar texture and larger name/health text to match the glass-panel look; the player frame no longer dims out of combat.
- Blizzard's full-width XP bar is hidden; the minimap XP strip replaces it, sits below the minimap coordinates, shows a percentage and rested XP, and has a hover tooltip.
- The target aura row shows buffs as well as debuffs (debuffs first, yours leftmost).
- Tighter spacing between the player, pet, target-of-target frames and aura rows.
- Action buttons are restyled flat: Blizzard's slot art, rounded icon mask and glows are removed, and bars 5–7 are included.
- Party frames show health values; role badges sit beside each frame.
- Group frames update per unit instead of redrawing all 40 cells on every health tick; out-of-range dimming refreshes continuously; offline/dead members are greyed; Blizzard party frames are hidden.
- Control Center redesigned as a flat Moon-themed panel with grouped options; options that don't apply on the client (cooldown tracker, swing timer, combat fade with the bar cluster) are hidden. Previously it exposed every option (swing timer, nameplates, timestamps, AFK screen, repair, fast loot), has a Reload UI button, and closes with Esc. The bag window closes with Esc.
- A module that errors on load no longer stops the rest from loading.
- Version is read from the `.toc` (set by the packager); `/tnui version` prints it.

## v2.2.0
- Initial public release.
