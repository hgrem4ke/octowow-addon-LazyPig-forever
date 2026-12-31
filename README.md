# LazyPig — OctoWoW Forever

Automatic loot rolls, quests, vendors, invitations and shortcuts, with the OctoWoW raids and items. An adaptation of [Obsideus' LazyPig](https://github.com/obs1deus/obsideus_lazypig) 6.0.11.

Target client: OctoWoW Forever (interface 16001).

**Status:** 7.0.1 tried in game on 2026-12-31, no errors reported. Zul'Gurub rolls work in game; the other raids and the OctoWoW items are still to be confirmed.

## How it works

The 1.12 addon replaces the game's own functions. The modern client has none of them, and replacing the new ones would break protected buttons in combat, so the code was rewritten on the modern functions. Nothing of the game's interface is replaced.

### Loot rolls
Choose Need, Greed, Pass or "By hand" for each category in `/lp`. At first only Corrupted Sand and Necrotic Runes are rolled (Need); everything else waits for your choice, because a roll cannot be taken back.

- Classic raids: Zul'Gurub, Molten Core, Blackwing Lair, Ahn'Qiraj, Naxxramas, and Alterac Valley.
- OctoWoW: Corrupted Sand (Black Morass), Arcane Essence and Overcharged Ley Energy (Karazhan), Dreamscale and dream fragments (Emerald Sanctum).
- Your own items: drag them into the window, or use the commands below. They come before the other rules.

### Shortcuts

| Keys | Action |
| --- | --- |
| Ctrl+Alt | Roll on green items, confirm a window, accept or start a trade, send the mail |
| Ctrl+Shift | Follow the target |
| Alt+Shift | Inspect the target |
| Ctrl+Alt+Shift (0.8 s) | Logout |
| Alt at a vendor | Sell grey items and repair |
| Shift at an NPC | Take and hand in quests, repeat the one you clicked |

AltGr counts as Ctrl+Alt. Nothing happens while you are typing.

### Also
Invitations, summons, resurrections, duels, battleground release and exit, skipping useless conversations, dismounting, removing Salvation and mana buffs, chat filters.

## Commands

- `/lp` or `/lazypig`: options.
- `/lp need <item>`, `/lp greed <item>`, `/lp pass <item>`, `/lp remove <item>`: your own items.

## Differences from the 1.12 version

- Already done by the client: right-clicking an item into the mail, a trade or the auction house, and splitting stacks.
- Not included, because the client reserves them for a real click or probably does: joining and entering battlegrounds, posting and buying at the auction house, targeting the flag carrier.
- Buffs are removed automatically only out of combat. In combat, use the "Remove Salvation" key binding.
- In dungeons and raids, plain NPC sentences are never chosen automatically: they often start an event or a boss.

## Installation

1. On GitHub, use **Code → Download ZIP** and unzip it.
2. Copy `_LazyPig` into `_forever_\Interface\AddOns` inside your game folder.
3. Restart the game completely (a `/reload` is not enough for new files).

See also `_LazyPig/LISEZMOI.md` (French).

## Credits

Ogrisch, mrmr, Lexie, TrumpetX and Obsideus for LazyPig.

## Licence

The original repository gives no licence. Ask its author before distributing this version.

See [CHANGELOG.md](CHANGELOG.md) for the history of this repository.
