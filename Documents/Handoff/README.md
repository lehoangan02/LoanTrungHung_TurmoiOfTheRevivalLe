# Handoff: building everything on the Thinker board

**Stopped on 25 December 2026.** The plan was to build the whole
[RevivalLe board](https://web.thinkerapp.org/projects/f0acc49e-f55a-42a1-a4ba-ca8506de525c) with 29 agents at once.
They hit the usage limit within about ten minutes, while most were still reading and researching.

**No new level exists yet.** Since the stop, one item is done: Ball Drop now keeps the camera on the ball and turns with
`crankTurn`. All 35 tests pass (`love . test`). Nothing is committed.

- [What exists now](#what-exists-now)
- [What is left](#what-is-left), one section per part, with what the board asks for
- [Decisions to confirm](#decisions-to-confirm)
- [History and reference notes](history-notes.md)

> **Update:** the work described as unfinished below has since been done. Read [Where it stands now](#where-it-stands-now) first.

## What exists now

### Shared code, working

| File | What it adds |
| --- | --- |
| [LevelEnum.lua](../../Game/Levels/LevelEnum.lua) | Names for nine new levels |
| [LevelLoader.lua](../../Game/Levels/LevelLoader.lua) | One table of level files. A new level goes in `Game/Levels/<Name>/<Name>Level.lua` |
| [LevelList.lua](../../Game/Levels/LevelList.lua) | Story order, titles, thumbnail numbers, and `LevelList.next(level)` |
| [InputManager.lua](../../Game/Input/InputManager.lua) | `InputManager.crankTurn`: radians turned this frame. Counts every click and is the same at any frame rate |
| [Scene.lua](../../Game/Levels/MusicGroove/Scenes/Scene.lua) | What each scene of the rhythm level must provide |
| [GameManager.lua](../../Game/GameManager.lua) | Asks for the `ball_morph` transition when a level picks `TransitionEnum.BallMorph` |
| [Driver.lua](../../Tests/Driver.lua), [Parts.lua](../../Tests/Parts.lua) | `love . play <part>` names for the new levels |

Only Ball Drop uses `crankTurn`, and no level uses `LevelList` yet. Opening one of the nine new levels, for example with
`love . play thanglong`, gives an error until its file exists. The menus don't show them.

### Started, not finished

- **AS5600 knob driver:** [AS5600.py](../../Game/Services/AS5600.py), [AS5600.lua](../../Game/Input/AS5600.lua) and
  changes to [HardwareInput.py](../../Game/Services/HardwareInput.py). Only the syntax has been checked. It has never run on
  the Raspberry Pi, and the game doesn't read it yet. See [AS5600 knob](#as5600-knob).
- **The two Qing generals:** six images for the rhythm level, in `Resources/Images/MusicGroove/Generals/`, with their
  text grids in `Tools/Art/sprites/musicgroove-generals-*.txt`. No code uses them.

![Tôn Sĩ Nghị and Sầm Nghi Đống in color, gray and black and white](images/generals.png)

### Your own changes from before

Still here, unchanged and uncommitted: the exit arrow, its tests, `Tools/`, the art guide, and edits to
`ball-drop-feel.md` and the root README.

## How to continue

1. Commit what is here, so the next step starts clean. Your earlier changes are mixed in, so check the diff first.
2. Build **one part at a time**, and finish it with a test before starting the next.
3. For a level: create `Game/Levels/<Name>/<Name>Level.lua`, end it with `LevelList.next(...)`, read the crank from
   `InputManager.crankTurn`, and add `Tests/Cases/<name>.lua`.
4. Draw art with [Tools/Art/art.py](../../Tools/Art/art.py), following [the art guide](../Research/generating-art.md).

**Suggested order:** finish the demo first (Ball Drop, cannon, transition, cutscenes), then menus and saved progress, then new
levels. The demo levels already work, so each fix there shows up in the game straight away.

### Traps

- `LevelEnum` is a global in `LevelLoader.lua` because `BallDropLevel.lua` and `BlastFortLevel.lua` read it. Making it local
  crashes Ball Drop. Add `local LevelEnum = require("Game.Levels.LevelEnum")` to both files first.
- `love . test` and `love . shot` open a real window.
- `KY040.lua` takes everything that arrives on UDP port 5005, so the AS5600 uses 5006.

## Where it stands now

Everything below that can be done without you, the Pi or a knob is built. **90 tests pass** (`love . test`). Nothing is
committed. **No level has been played by hand**, so difficulty, speeds and timing are guesses, and the new levels use
plain shapes where finished art should go.

**Left for you:**
- Play each level (`love . play <name>`) and say what feels wrong.
- Pi: solder the AS5600, run `HardwareInput.py`, try the knob, and run `VL53L0X.py` for the scouting zoom. Neither script has run on a Pi.
- Check the AS5600 magnet warning bits against its datasheet.
- **Rhythm level, scene 10:** the sign says "Gò Đống Đa", not the board's "Thăng Long Chinatown" (see the end of this page).
  `MOUND_LABEL` in `Scenes/List.lua` changes it.
- **Rhythm level, scene 5:** check the caption.
- **Ending:** the flag pages play first, then the gunboat pages.
- The four-second wait is in the soldier scene (`SoldierDropBallLevel.lua`, `asyncWait(4)`), not Ngọc Hồi. It is unchanged.
- The two Details pictures, *levelparts* and *laststar*: what should they change?
- Choose a cutscene style: see [cutscenes-in-love.md](../Research/cutscenes-in-love.md).
- Costumes, battlefields and maps: only the rough notes exist.

The list below is kept as the record of what was asked. The new levels have no checkboxes: all of them are built.

## What is left

### Finish the demo

**Ball Drop** — problems and fixes are listed in [ball-drop-feel.md](../Problems/ball-drop-feel.md).
- [x] Turn the world with `crankTurn`, and lock the camera to the ball.
- [ ] **You:** try the knob on the Pi, and adjust `worldTurnPerCrank` if 9° per click feels wrong.
- [ ] Three parts: a simple one, one with stars and interesting items, then a hard one with traps that lead into spikes, fires and enemies.
- [ ] Five stars (the map has three), each harder to get than the last, as a difficulty the player chooses.
- [ ] A hinged heavy bar with an obstacle under it. The player swings the bar up, then dashes through the gap before it closes.
      The bar is slow and heavy, with lots of inertia.
- [ ] A minecart as an extra life: it explodes on touching an enemy and the ball is saved.

The versions of the unticked items built earlier were removed on 25 December 2026. An builds this level.

**Loading the cannon and shooting**
- [x] When the gunner loads, the stars fly from the bar at the top left into the cannon, with "+ explosive power".
- [x] Explosion size: 0–2 stars small, 3–4 medium, 5 a full explosion on the Qing camp.
- [x] A red or green line on the screen edge showing the correct zone, and a dotted line from the cannon to the edge in the
      matching color.
- [x] Aim at the enemy cannon on the fort wall. Today angles of 4–23° and 71–74° hit, so the green zone must match that.
- [x] Next Level goes to the start menu. It should go on to the next level.

**Intro cutscenes**
- [x] The tower rolls forward behind men holding shields over their heads. A cannon ball disables the top two floors.
      The third floor shouts that it has no ammo. Zoom in, and the man on top drops a ball down.
- [ ] Ngọc Hồi waits four seconds on its loading screen. No other level does. Find out if that is wanted.

**Ball-morph transition**
- [x] Slide up from the soldier scene into Ball Drop. The old scene's ball becomes the new one and the background color blends across.
      `GameManager` asks for `ball_morph`, but `TransitionEnum` and `Game/Transitions` don't have it yet.
- Suggested interface: both levels offer `getTransitionBall()` returning `{ x, y, radius, background = {r, g, b} }`
  in 240×240 coordinates.

### Menus and shared screens

- [x] State flow: New game opens the first level; Continue opens the latest level reached; the level list opens any level and
      returns to the start.
- [x] Save progress in a new `Game/Progress.lua`, and record each level from `GameManager`.
- [x] Build the level selector from `LevelList`. It has five cards today and needs pages or scrolling.
- [x] Draw thumbnails 6–14 in `Level_Thumbnails.png`. The numbers are in `LevelList.lua`.
- [x] The button outline should glide between buttons.
- [x] The speech bubble should grow to fit any message, and animate in and out.
- [x] The pause menu's options do nothing today. Decide what they should do.

### AS5600 knob

- [ ] **You:** buy and solder the sensor, attach the knob, and print the case.
- [x] Add `AS5600:takeTurn()` to `InputManager:CalculateCrankTurn`, and call `AS5600:close()` when the game quits.
- [x] Write a test that sends fake messages to port 5006: `AS5600 <run id> <total counts>`, 4096 counts per turn.
- [ ] On the Pi: install `smbus`, check that `i2cdetect -y 1` shows `0x36`, and run `python3 HardwareInput.py`. Use `--reverse` if it
      turns the wrong way.
- [ ] Wire `DIR` to ground, so clockwise counts up. A loose `DIR` pin gives erratic readings.
- [ ] Check the magnet warnings against the AS5600 datasheet. The bit positions in the code came from its sister chip, the AS5601.
- [x] Write the wiring into [Documents/Hardware](../Hardware/README.md).

### New levels

**Thăng Long 1592** (`ThangLong`)
- Cavalry that can only ride in circles, like CatchaDiablos. The crank makes them run.
- Set at the Cầu Dền gate and Phấn Thượng.

**Nguyễn Ánh's escape** (`PhucAnhEscape`)
- Nguyễn Văn Trị carries Nguyễn Ánh with both arms, so the player only controls his legs, like Tiny Turnip.
- Mekong Delta swamp with crocodiles. It should look much richer than Tiny Turnip; study Crossy Road.
- Dark, worn, muddy clothes. No gold robe and no shiny armor.

**Elephant charge** (`ElephantCharge`), just before the demo levels
- Quang Trung on an elephant at the left, while the world scrolls. It ends at the fort.
- The elephant is slower than infantry and much slower than horsemen.
- A button picks the weapon, time slows for a limited while, and the crank aims.
- Obstacles and designed waves. Enemies show a warning, then attack in a fixed direction, as in Soul Knight.
- The elephant's scream frightens horses a lot and infantry a little.

**Thị Nại naval battle** (`ThiNai`)
- Boats, similar to Plunder, with sun glare like P-Racing. Research boarding if it is used.
- Write the design and storyline first. The board also asks for a reusable skill about boat warfare.

**Rhythm level** (`MusicGroove`), like Otto's Galactic Groove. Scenes in order:
1. Gongs.
2. Tôn Sĩ Nghị and Sầm Nghi Đống pop up, then float, with their titles.
3. Battle on the Thọ Xương river, based on the Qing painting.
4. Map of northern Vietnam: a small dragon, and a big Qing dragon squeezing it.
5. Marching troops, stopped at a mountain marked with a red X. The caption is hard to read; it may say
   "Mười vạn quân do ngài Quang Bình … ngăn đoàn quân tiến". **Please check it.**
6. The Tây Sơn march, sleeping men carried by others, and Quang Trung at Tam Điệp.
7. "Đợi mùng năm": tearing pages off a calendar.
8. Quang Trung on an elephant. Crank to blast through, with bronze drum patterns.
9. Sầm Nghi Đống as a toy in Zhuang, then Qing clothes. Crank to squeeze the knot until the head pops off.
10. Bodies fall onto the mound with vibration, then the label "Thăng Long Chinatown" is slapped on.

Use an original song, or a recording you have the rights to.

**Ending** (`Ending`), when Nguyễn Ánh wins. The board has two sets of sketches and doesn't say how they join:
- *Flags, 6 pages:* a blank page pushes up to Gia Long on his throne; half of it pushes down to show Siam, Bourbon and Manchu emblems;
  a roulette lands on the fleur-de-lis; it breaks into a red, black and blue flag; blood drips and the flag grows; it shrinks into
  the top left corner of a yellow flag.
- *Gunboat, 8 pages:* a gunboat with deck guns; it rotates and turns into the map of Vietnam; a large door stands up on the map;
  a cannon shell flies in and hits where the doors meet; they blast open. Speed lines show it is "fast and serious".

**Three ideas from the long note on Board01**
- `CourierRide`: steer with the crank.
- `Scouting`: shoot photos. The crank moves left and right, buttons move up and down, and moving your face closer zooms.
  A photo counts if the target is near enough to the center and the zoom is in range. Needs the VL53L0X distance sensor and a
  keyboard fallback.
- `OctopusArm`: the player is an octopus arm fighting planes and helicopters, with smooth, springy movement and a gun.

### Research and guides the board asks for

- [ ] Costumes for every side and role, and battlefields and maps. A start is in [history-notes.md](history-notes.md).
- [x] Walk cycles: watch the board's videos, then write a reusable skill.
- [ ] Cutscene style: look at the [huashu-art-motion skill](https://github.com/alchaincyf/huashu-art-motion) and choose a style together.
- [x] How to make cutscenes in LÖVE.

## Not fully covered here

- **Board notes:** the requests are summarized above, not copied. Read the board's own pages for the full history, weapon, costume and
  Qing equipment notes, mainly *Quang Trung riding elephants*, *Thang Long 1592* and *NguyenPhucAnh running away*.
- **Two Details pictures:** *levelparts* shows a Ball Drop layout and *laststar* shows the ball above a chest beside spikes. They have
  no written instructions, so ask what they are meant to change.
- **Crankin's Time Travel Adventure** is on the References page, but no planned level uses its idea of controlling time to move the player.
- **Agents' research:** the notes keep the main findings from their searches and pages, not every page they opened.
- **Draft scripts** in [drafts](drafts): walking figures (`puppet.py`, `soldiers.py`), a picture of the whole Ball Drop map
  (`render_map.py`) and moon dates (`astro.py`). Unreviewed, and some write to a temporary folder, so fix their paths first.

## Decisions to confirm

I made these choices to get started. All are easy to change now.

| Choice | Where |
| --- | --- |
| Levels run by date: 1592, 1785, 1788, 1789, 1801, 1802 | `LevelList.lua` |
| The steering game is the rider who took news of the Qing invasion to Phú Xuân. The board says spaceship, plane or car | `CourierRide` |
| The camera game is a scout with a spyglass, sketching Qing camps | `Scouting` |
| The octopus fights armed kites and bamboo-copters, as a bonus outside the story | `OctopusArm` |

**Think about the label "Thăng Long Chinatown".** It can read as a joke about Chinese people today, not about the Qing army.
