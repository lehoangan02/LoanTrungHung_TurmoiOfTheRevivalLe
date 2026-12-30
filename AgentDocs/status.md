# Project status

Where the [RevivalLe board](https://web.thinkerapp.org/projects/f0acc49e-f55a-42a1-a4ba-ca8506de525c) work stands, as of
25 December 2026. Everything that can be done without An, the Pi or a knob is built. **No level has been played by hand**,
so difficulty, speeds and timing are guesses, and the new levels use plain shapes where finished art should go.

What the board asked for is in [Design/board-requests.md](../Documents/Design/board-requests.md).

## Left to do by hand

- [Story and history for each level](../Documents/Design/story.md) is a draft. Only the talk before Hà Tiên is in the game: An to
  approve them. Cards would need a shared screen between levels, like the page list in
  [EndingLevel.lua](../Game/Levels/Ending/EndingLevel.lua).
- Play each level (`love . play <name>`) and say what feels wrong.
- **[Thăng Long](../Documents/Design/thang-long.md):** the full map, the kill, the beard, the hazards, all the enemies, sixty scattered men who drift, notice and forget, kegs and pots that go off one by one, the fence jump and the high jump, spearmen who dash, men who spread out round the horse, the ring marks, the circle that bends at hard boundaries and round what it brushes, men who keep out of places no circle reaches, the fort, Easy, Medium and Hard with armor, the arrow that fades and the horsemen's straight charge are built in plain shapes. The armor's clang has not been heard by anyone. Not yet tried on the Pi. Passed by tests and pictures, not by hand. An tries it next
  (`love . play thanglong`); the steps after that are listed on that page. Code notes are in
  [implementation-notes.md](implementation-notes.md#thăng-long).
- [The escape level](../Documents/Design/escape.md) was rebuilt on 25 December 2026, then its movement redone from measured footage. Passed by a script, not by hand: try
  `love . play phucanhescape`, and check the choices listed on that page.
- Pi: solder the AS5600, run `HardwareInput.py`, try the knob, and run `VL53L0X.py` for the scouting zoom. Neither script has run on a Pi.
- Check the AS5600 magnet warning bits against its datasheet.
- **Rhythm level, scene 10:** the sign says "Gò Đống Đa", not the board's "Thăng Long Chinatown" (see [the note below](#decisions-to-confirm)).
  `MOUND_LABEL` in `Scenes/List.lua` changes it.
- **Rhythm level, scene 5:** check the caption.
- **Ending:** the flag pages play first, then the gunboat pages.
- The four-second wait is in the soldier scene (`SoldierDropBallLevel.lua`, `asyncWait(4)`), not Ngọc Hồi. It is unchanged.
- The two Details pictures, *levelparts* and *laststar*: what should they change?
- Cutscenes: An to judge the redrawn [1920x1080 Hà Tiên shot](../Documents/Design/story.md#cutscene-style), then decide the 240x240 form. See
  [cutscenes-in-love.md](Guides/cutscenes-in-love.md).
- [The talk before Hà Tiên](../Documents/Design/hatien-dialog.md) is in the game before level 2, and as a 1920x1080
  click-through player. An to judge the story, the lines, the maps and how it reads at 240x240.
- Costumes, battlefields and maps: only the rough notes exist.
- Ball Drop: the unticked items in [the board requests](../Documents/Design/board-requests.md#finish-the-demo). An builds this level.

## Adding a level

1. Create `Game/Levels/<Name>/<Name>Level.lua`, end it with `LevelList.next(...)`, read the crank from
   `InputManager.crankTurn`, and add `Tests/Cases/<name>.lua`.
2. Draw art with [Tools/Art/art.py](../Tools/Art/art.py), following [the art guide](Guides/generating-art.md).

Shared code a level builds on:

| File | What it adds |
| --- | --- |
| [LevelEnum.lua](../Game/Levels/LevelEnum.lua) | Names for nine new levels |
| [LevelLoader.lua](../Game/Levels/LevelLoader.lua) | One table of level files. A new level goes in `Game/Levels/<Name>/<Name>Level.lua` |
| [LevelList.lua](../Game/Levels/LevelList.lua) | Story order, titles, thumbnail numbers, and `LevelList.next(level)` |
| [InputManager.lua](../Game/Input/InputManager.lua) | `InputManager.crankTurn`: radians turned this frame. Counts every click and is the same at any frame rate |
| [Scene.lua](../Game/Levels/MusicGroove/Scenes/Scene.lua) | What each scene of the rhythm level must provide |
| [GameManager.lua](../Game/GameManager.lua) | Asks for the `ball_morph` transition when a level picks `TransitionEnum.BallMorph` |
| [Driver.lua](../Tests/Driver.lua), [Parts.lua](../Tests/Parts.lua) | `love . play <part>` names for the new levels |

## Traps

- `LevelEnum` is a global in `LevelLoader.lua` because `BallDropLevel.lua` and `BlastFortLevel.lua` read it. Making it local
  crashes Ball Drop. Add `local LevelEnum = require("Game.Levels.LevelEnum")` to both files first.
- `love . test` and `love . shot` open a real window.
- `KY040.lua` takes everything that arrives on UDP port 5005, so the AS5600 uses 5006.

## Decisions to confirm

I made these choices to get started. All are easy to change now.

| Choice | Where |
| --- | --- |
| Levels run by date: 1592, 1785, 1788, 1789, 1801, 1802 | `LevelList.lua` |
| The steering game is the rider who took news of the Qing invasion to Phú Xuân. The board says spaceship, plane or car | `CourierRide` |
| The camera game is a scout with a spyglass, sketching Qing camps | `Scouting` |
| The octopus fights armed kites and bamboo-copters, as a bonus outside the story | `OctopusArm` |

**Think about the label "Thăng Long Chinatown".** It can read as a joke about Chinese people today, not about the Qing army.
