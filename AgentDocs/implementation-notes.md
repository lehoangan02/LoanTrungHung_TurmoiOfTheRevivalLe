# Implementation notes

Code-level detail for the requests in [board-requests.md](../Documents/Design/board-requests.md). The requests themselves live
only there.

## Interfaces and menu work

- Suggested interface: both levels offer `getTransitionBall()` returning `{ x, y, radius, background = {r, g, b} }`
  in 240×240 coordinates.
- [x] Save progress in a new `Game/Progress.lua`, and record each level from `GameManager`.
- [x] Build the level selector from `LevelList`. It has five cards today and needs pages or scrolling.
- [x] Draw thumbnails 6–14 in `Level_Thumbnails.png`. The numbers are in `LevelList.lua`.

### AS5600 knob

- [ ] **You:** buy and solder the sensor, attach the knob, and print the case.
- [x] Add `AS5600:takeTurn()` to `InputManager:CalculateCrankTurn`, and call `AS5600:close()` when the game quits.
- [x] Write a test that sends fake messages to port 5006: `AS5600 <run id> <total counts>`, 4096 counts per turn.
- [ ] On the Pi: install `smbus`, check that `i2cdetect -y 1` shows `0x36`, and run `python3 HardwareInput.py`. Use `--reverse` if it
      turns the wrong way.
- [ ] Wire `DIR` to ground, so clockwise counts up. A loose `DIR` pin gives erratic readings.
- [ ] Check the magnet warnings against the AS5600 datasheet. The bit positions in the code came from its sister chip, the AS5601.
- [x] Write the wiring into [Hardware](Hardware/README.md).

## Unused art

- **The two Qing generals:** six images for the rhythm level, in `Resources/Images/MusicGroove/Generals/`, with their
  text grids in `Tools/Art/sprites/musicgroove-generals-*.txt`. No code uses them.

![Tôn Sĩ Nghị and Sầm Nghi Đống in color, gray and black and white](images/generals.png)

## Research and draft scripts

- **Agents' research:** the notes keep the main findings from their searches and pages, not every page they opened.
- **Draft scripts** in [Tools/Drafts](../Tools/Drafts): walking figures (`puppet.py`, `soldiers.py`), a picture of the whole Ball Drop map
  (`render_map.py`) and moon dates (`astro.py`). Unreviewed, and some write to a temporary folder, so fix their paths first.

## Escape level

- Design: [escape.md](../Documents/Design/escape.md). Code: [PhucAnhEscapeLevel.lua](../Game/Levels/PhucAnhEscape/PhucAnhEscapeLevel.lua);
  footholds and crocodiles are tables at the top. After moving one, run `love . test phucanh`.
- The pose is `Level:offset(side, crank angle)`; the knees are solved from hip and foot in `Level:knee`.
  Keep `HIP` clear of the circle the feet run on: at 1.5 pixels from a foot, the knee jumped 20 pixels in one degree.
- Holding the knob needs `ENCODER_BUTTON_UP`, sent by [KY040.py](../Game/Services/KY040.py). Not tried on the Pi.
- Measuring the video: its crank and button overlay sits under a 400x240 game screen at scale 2.6125, origin 437,55 in
  the 1080p frame.
- Reference footage: the *Tiny turnip* GIF on the Milanote References board, and the five GIFs on
  `play.date/games/tiny-turnip/`. To see single frames, decode a GIF in the browser pane with `ImageDecoder` and draw a
  contact sheet on a canvas.

## Thăng Long

Design: [thang-long.md](../Documents/Design/thang-long.md). Code in `Game/Levels/ThangLong/`:

| File | What it holds |
| --- | --- |
| [Map.lua](../Game/Levels/ThangLong/Map.lua) | Every position (`Map.at`), what blocks the horse, and the soldiers' routes |
| [ThangLongLevel.lua](../Game/Levels/ThangLong/ThangLongLevel.lua) | Riding, the men's posts and moves, shots, camera |
| [Jump.lua](../Game/Levels/ThangLong/Jump.lua) | Which stretches of a ring are blocked, and which the horse can jump |
| [Strike.lua](../Game/Levels/ThangLong/Strike.lua) | Timing and drawing of the kill |
| [Beard.lua](../Game/Levels/ThangLong/Beard.lua) | The hanging chain of points |
| [Art.lua](../Game/Levels/ThangLong/Art.lua) | All other drawing, plain shapes for now |

- After moving anything on the map, run `love . test thanglong thanglongfort thanglongguard thanglongjump`. It fails if a fighting area has room for a lap in under 25% of ring
  positions, or if the horse or soldiers cannot get from the gate to the river. Measured: 32% (the
  stakes) to 60% (F4 to F5). It also fails if two things overlap or a plant stands on a dike.
- Riding uses `InputManager:isKnobButtonHeld()`, like the escape level. Not tried on the Pi.
- `love . play thanglong-strike` starts one lap from a kill. Other parts: `-jump`, `-kegs`, `-pots`, `-cuma`, `-thrower`, `-horseman`, `-fort`, `-courtyard`,
  `-captain`, `-river`.
- An object's `x, y` is where it touches the ground. `Art.standing` cuts everything upright into pieces with a `base`, and
  `Art.drawSorted` draws them from back to front with the men and the horse. Fences are one piece per stake.
- The groves are placed by hand in `Map.lua`; the bushes and reeds between them are scattered by a fixed seed, so they are the same
  every time. A `thicket` is an invisible solid block at the end of a fence, with bamboo and bushes drawn on it.
- Crates, kegs and pots share `Map.breakables`, but only crates stop the horse; each game gets its own copy, because a lit fuse is kept on the keg. The soldiers'
  routes are worked out once with everything standing, so they still walk round kegs that are gone.
- The fort's gates are `door` entries in `level.breakables`, so they stop the horse and shots, but nothing breaks them. The stakes
  in the gaps are `bar` entries there too. `runFort` shuts and opens the gates. The men's routes ignore doors and bars, which is
  how men left behind walk through them.
- Jumping: `Jump.stretches` samples the whole ring every `Jump.STEP`. `Level:ride` and the ring's colours (`Level:marks`) both
  read it, so they cannot disagree. A stretch is jumpable when only `wood` solids block it and it is no longer than `Jump.MAX_ARC`
  (2 radians). `level.leap` is a jump under way; `Level:fly` finishes it whatever the input. `level.jumps` and `level.mending`
  hold the count; `JUMPS`, `JUMP_BACK` and `LEAP_SPEED` are at the top of `ThangLongLevel.lua`.
- Barred fences: `Level:canLeap(stretch, cx, way)` refuses a westward jump over a fence whose `level.barred` is set. The ride and
  `Level:marks` both ask it; `Level:barredFence` also lets the marks judge a ring while aiming, when the direction is unknown.
  It is decided live, so only the stretches are cached.
- `Level:stretches` caches per ring and obstacles. Code that adds, removes or moves a blocking thing must add one to
  `level.changes`. Only the horse jumps: men use their own movement.
- Sections are `Map.sections`, each starting at its `west` line. `POSTS`, `AMBUSHES` and `HORSEMEN` in `ThangLongLevel.lua` place
  the men by section number. `level.section` is the one the horse has reached.
- One-way rule: every move of a man (walk, lunge, charge, push) goes through `Level:goesBack`. A man west of the horse's section is
  marked `entering` and `comeAfter` walks him in along `level.ways`. It moves him directly, without collision.
- Fort queue: `Level:admit` gives followers `admitted` (at most `FORT_GUESTS`); the rest stand at `Level:place` spots outside the
  west gate. `level.hurry` is set while nobody is inside. `Level:shutOut` is what the arrow skips.
- A hiding man has `enemy.hiding`, an entry of `level.hides` that `Art.hide` draws. It stays on the field as an empty bush.
- `level:startAt(ux, uy)` puts the horse further along and removes the men of earlier sections. Use it in tests and parts, not a bare
  `level.x`, unless the men behind are meant to follow.
- Restart points: `level.reached` survives only when the lost banner's Retry sets `retrying` (in `Kit.lua`). Any other way into the
  level starts from the breach.
- The captain's `BEAT` has to pass within `BLAST` or `CLOUD` of every set in the courtyard. A test checks this.
- A keg's blast is a `Strike` made by `Strike.blast`, so its bodies work as for a lap.
- `enemy.kind` is `spear`, `gun`, `pot`, `horse` or `captain`. A man with no `section` (most tests) always
  fights and has no one-way rule.
- The numbers for spears, guns, the fort queue, throwing, charging, fuse, blast, cloud and slowing are at the top of `ThangLongLevel.lua`.
