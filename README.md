# WoW Mobile: Glass HUD

Your game screen in glass. An app for [WoW Mobile](https://github.com/boyaloxer/wow-mobile), in World of Warcraft: Forever.

![Glass HUD: unit frames, a rogue's tracker and the action bars in glass](docs/glass-hud.jpg)

- **All of it matches.** Your frame, target, focus and pet, cast bars, minimap, quests, action bars, bags, buffs and chat.
- **Every part has a switch.** Turn one off and the game's own comes back at once.
- **The game's frames stay in charge.** Edit Mode moves them, and clicks, keys and macros work as always.
- **Arrange my screen.** One tap puts everything in its place, in a new Edit Mode layout beside your own. Another brings yours back.
- **A tracker for rogues.** Combo points, energy, swings, cooldowns, poisons, procs and more. It only shows things; it never presses anything for you.
- **Smooth chat.** Scrolling never stops at half a line.
- **Matches Details.** Its windows get the same glass, and its settings aren't changed. "Arrange my screen" also moves its first window and makes it as wide as the bags under it.

Party, raid and boss frames are not changed.

## Install

1. Install [WoW Mobile](https://github.com/boyaloxer/wow-mobile).
2. Press **Code**, then **Download ZIP**. Put the folder from it in `World of Warcraft/_forever_/Interface/AddOns` and rename it to `WoWMobile_HUD`.
3. Restart the game, type `/phone` and open Glass HUD.

## Good to know

- `/hud app` opens the switches. `/hud` brings the quest list back if you moved or closed it.
- In the chat, Shift and the mouse wheel go to the first or newest line, and Ctrl goes a page. The combat log keeps the game's own look.
- The frames show shields, incoming heals, the cost of the spell you're casting, and threat as the color of the ring. They leave out two things the game's
  own have: the trail of health just lost, and the countdown of the PvP flag.
- With the game's option for combined bags on, the reagent bag and the keys join the others in one window.
- The tracker is set up for each character: what it shows, how large, and where.

## For developers

`python3 tools/test.py` runs the app in a simulated game. It needs [wow-mobile](https://github.com/boyaloxer/wow-mobile) in the folder beside this one.

## License

Copyright (C) 2026 boyaloxer. Free software under the [GPL-2.0-only](LICENSE).

Forks are welcome. The license asks you to keep the copyright notices, say what you changed, and share your version's source under the same license.
Please also link back here and give your version a name and an icon of its own, so nobody mistakes it for this one.

Not affiliated with Blizzard Entertainment.
