# Changelog

## 2026-12-31 — 7.0.1

### Changed
- In 5-player dungeons, as in raids, plain NPC sentences are no longer chosen automatically.

### Fixed
- "Hide others' rolls" no longer hides the winner when the message says "Won:".
- When the client refuses an action, LazyPig no longer acts as if it had worked: no false message, and the window stays open.

### Checked
- Tried in game on 2026-12-31, no errors reported. Zul'Gurub rolls work in game; the other raids and the OctoWoW items are still to be confirmed.

## 2026-12-26 — 7.0.0, first version for OctoWoW Forever

### Added
- Rewrite of LazyPig 6.0.11 for the modern client.
- OctoWoW items: Corrupted Sand, Arcane Essence, Overcharged Ley Energy, Emerald Sanctum fragments.
- A list of your own items, with a choice for each.
- Key bindings to remove Salvation and drop the flag in combat.

### Changed
- Categories use exact item names where a word such as "Coin" or "Idol" would also catch OctoWoW items.
- Automatic rolls start on "By hand", except Corrupted Sand and Necrotic Runes.
- Ctrl+Alt confirms only a list of harmless windows, never a deletion.

### Checked
- 69 simulated checks. Not yet tried in game.
