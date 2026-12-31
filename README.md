# WoW Mobile: Glass HUD

Your game screen in the glass look of [WoW Mobile](https://github.com/boyaloxer/wow-mobile): your frame, your target, its target, your focus and your pet, the cast bars, the minimap, the quests you follow, the action bars, the bags, the buffs and the chat.
Each part has its own switch, in the app Glass HUD on the phone, and turning it off brings the game's own back at once.

The game's frames stay where they are and keep working. Edit Mode moves them, and clicks, keys, macros, buffs and debuffs are the game's own. The quests can be dragged by their title, made small or closed, and stay so. `/hud` brings them back, `/hud app` opens the switches.

Rogues also get a tracker: combo points, energy, the swing of each hand, the global cooldown, and their abilities with cooldowns and the time their effects have left, poisons and trinkets, procs, short buffs and debuffs, the distance to the target, how far the two swings are apart, stealth and lockpicking. It only shows. Which of it, how large and where is set in the app, for each character.

"Arrange my screen" in the app puts everything in its place: a new layout in Edit Mode, called WoW Mobile, beside your own. One tap brings yours back.

The chat has a smooth scroll that never shows half a line. Shift and the mouse wheel go to its first or newest line, Ctrl a page. The combat log keeps the game's own.
Windows of the addon Details get the same glass; its settings aren't changed.

For WoW Forever. Needs WoW Mobile 3.0.0-alpha44 or newer. Tests: `python3 tools/test.py`, with the repository `wow-mobile` beside this one.

GPL-2.0-only. Copyright (C) 2026 boyaloxer.

On the frames: shields, heals on their way and what swallows them, what the spell you are casting will cost, threat as the color of the ring, and small signs for leader, role, PvP, rest, ready checks, raid group and quest bosses. Not shown, though the game's own frames have it: the trail of health just lost, and the countdown of the PvP flag. Party, raid and boss frames are not touched.

The bags are one window: with the game's option for combined bags on, the reagent bag and the keys join the others. A click on any bag of the bar opens all of them, and the next closes them. The arrows that turn the main bar to another page are gone. Combo points are five drops of glass around the corner of your target.
