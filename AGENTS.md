# TokyoNightUI Project Rules

## Target Client: World of Warcraft: Forever ONLY
- **Support World of Warcraft: Forever (`Interface: 16001`, modern 12.x engine) exclusively — no other WoW version (no Classic Era, TBC/Wrath/Cata/MoP Classic, or cross-version shims).**
- **Do NOT add legacy pre-12.x fallback code or version-compatibility guards** (no `MainMenuBar`, `CastingBarFrame`, `PetActionBarFrame`, `StanceBarFrame`, `MultiCastActionBarFrame`, `MICRO_BUTTONS`, `PlayerFrameHealthBar`, `TargetFrameHealthBar`, `TargetFrameNameBackground`, `SortBags`, `GetWatchedFactionInfo`, `GetZonePVPInfo`, `GetMouseFocus`, `WorldMapTooltip`, `MinimapBorderTop`, `MinimapZoneTextButton`, `MiniMapTracking`, or `if C_Container then` / `if EventRegistry then` / `if TooltipDataProcessor then` checks).
- Call modern 12.x APIs directly (`C_AddOns`, `C_Container`, `C_Item`, `C_CurrencyInfo`, `C_Reputation`, `C_NamePlate`, `C_EditMode`, `C_UnitAuras`, `C_Map`, `C_PvP`, `C_NewItems`, `C_EventUtils`, `GetMouseFoci`, `TooltipDataProcessor`, `EventRegistry`, `Enum.*`, `NineSlice`, `MicroMenu`).
- **Retail-only globals absent on WoW: Forever:** `IsPlayerAtEffectiveMaxLevel` does not exist on WoW: Forever; check max level via `GetMaxPlayerLevel` / `GetMaxLevelForPlayerExpansion` and `UnitXPMax("player")`.

## GitHub Issues & Releases
- When shipping a release, update `CHANGELOG.md`, push `main` and an annotated `vX.Y.Z` tag (which triggers `.github/workflows/release.yml` -> CurseForge + GitHub Releases).
- Always close resolved GitHub issues as `completed`, create a closed **milestone** matching the release tag (`vX.Y.Z`), and assign the resolved issue(s) to that milestone.

## Modern 12.x Combat Safety & Taint Rules
- **Secret values (`issecretvalue`):** Always guard combat values (`UnitClass`, `UnitPowerType`, `UnitReaction`, `UnitIsConnected`, `UnitIsDeadOrGhost`, `UnitIsUnit`, chat text, frame sizes) with `ns:IsSecret(v)` before comparing or doing arithmetic.
- **No `BackdropTemplate` on Blizzard combat/secret-sized frames** (nameplates, party/raid frames, etc.): `Backdrop.lua:OnSizeChanged` calls `GetSize()` and errors when dimensions are secret numbers. Use pure C-anchored `Frame` + fill/edge `Texture`s instead.
- **No tainting Blizzard frames:**
  - Never write custom fields onto Blizzard protected/combat frames; track overlays in local weak tables (`setmetatable({}, { __mode = "k" })`).
  - Never call `HookScript` on Blizzard frames; use `hooksecurefunc` post-hooks or isolated event/poll frames.
  - Never add addon frames to `UISpecialFrames` (taints Esc menu / Edit Mode); use `ns:CloseOnEscape` (separate non-protected listener frame).
  - For clickable bag/item slots, use `SecureActionButtonTemplate` with `useOnKeyDown = false`, `type2 = "item"`, and `item2 = bag .. " " .. slot` so right-click runs Blizzard's untainted `UseContainerItem` regardless of the `ActionButtonUseKeyDown` CVar.

## Design Philosophy
- **Minimalistic TokyoNight Moon HUD:** Flat tiles, 1px borders, JetBrains Mono on crisp 2D UI elements (keep native proportional font on 3D-scaled world nameplates), 70% dark-glass default panel opacity.
- **Restyle in place, don't replace:** Keep Blizzard's native frames and Edit Mode layout intact wherever possible; focus on the always-on HUD rather than skinning popup menus (Talents, Spellbook, Professions, Communities, World Map).
