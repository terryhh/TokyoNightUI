# Changelog

## v2.3.0

### Fixed
- Flat textures and status bars rendered blank: media paths used single backslashes, which Lua strips.
- Frame backdrops (tooltips, action buttons) didn't resize with their frame.
- Aura rows, raid grid, cast bar, cooldown tracker and info strip couldn't be dragged in unlock mode; hidden frames (target, pet, cast bar) are now shown while unlocked.
- Combat fade could trigger "Interface action failed" on action bars; fading now only changes alpha.
- Chat channel shortening (`[G]`, `[P]`, `[2. Trade]`…) never applied; it now rewrites the formatted line. Temporary whisper windows are styled too.
- Target-of-target health never updated.
- Item-quality tooltip borders were overwritten by the default border.
- Cast bar now follows spell pushback; Blizzard's player cast bar no longer shows underneath.
- Ranged swing timer used melee attack speed.
- Auto-repair reported a repair even when you couldn't afford it.

### Changed
- Group frames update per unit instead of redrawing all 40 cells on every health tick; out-of-range dimming refreshes continuously; offline/dead members are greyed; Blizzard party frames are hidden.
- Control Center exposes every option (swing timer, nameplates, timestamps, AFK screen, repair, fast loot), has a Reload UI button, and closes with Esc. The bag window closes with Esc.
- A module that errors on load no longer stops the rest from loading.
- Version is read from the `.toc` (set by the packager); `/tnui version` prints it.

## v2.2.0
- Initial public release.
