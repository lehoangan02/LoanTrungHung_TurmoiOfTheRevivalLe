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
| [ThangLongLevel.lua](../Game/Levels/ThangLong/ThangLongLevel.lua) | Riding, how the men fight and follow, shots, camera, the Level Map's marks |
| [Men.lua](../Game/Levels/ThangLong/Men.lua) | The roster table, where each man starts, drifting, noticing and forgetting |
| [Kegs.lua](../Game/Levels/ThangLong/Kegs.lua) | Lighting, breaking and flinging single kegs and pots |
| [Ring.lua](../Game/Levels/ThangLong/Ring.lua) | The path round the ring's middle: a circle, bent inwards at hard boundaries |
| [Jump.lua](../Game/Levels/ThangLong/Jump.lua) | Which stretches of a ring are blocked, and which the horse can jump |
| [Strike.lua](../Game/Levels/ThangLong/Strike.lua) | Timing and drawing of the kill |
| [Beard.lua](../Game/Levels/ThangLong/Beard.lua) | The hanging chain of points |
| [Art.lua](../Game/Levels/ThangLong/Art.lua) | All other drawing, plain shapes for now |

- After moving anything on the map, run `love . test thanglong thanglongfort thanglongguard thanglongjump thanglongbend thanglongkegs thanglongmen thanglongroom thanglongroomplaces`. It fails if a fighting area has room for a lap in under 25% of ring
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
- A set is four 13 px entries sharing `set` (an id) and `cx, cy` (its middle), made by `Map.set`. A replacement set gets a new id.
- The fort's gates are `door` entries in `level.breakables`, so they stop the horse and shots, but nothing breaks them. The stakes
  in the gaps are `bar` entries there too. `runFort` shuts and opens the gates. The men's routes ignore doors and bars, which is
  how men left behind walk through them.
- **The path** (`Ring.lua`) is a radius for each angle round the middle, `nil` where it is the whole circle. For each of 126
  spokes it finds the furthest legal radius, down to `Ring.LEAST` (19, half of 38). Each angle takes the least of those within
  `2 * HALF` samples and averages that twice over `HALF` (7) to either side, which leaves no corner and never passes the legal
  radius. Where less than `LEAST` is legal the path runs into the boundary, and that shows red and stops him. What bends it is
  `Level:hard` (walls, shut doors, and for a middle east of a barred fence its solids and stakes) plus the water and map ends
  in `Map.canRide`. Everything soft is left to the jump.
- **The ring is its middle plus its path.** `Level:fit(aim)` puts the middle where the path round it passes through the horse
  (bisection, using `Ring.radius`, which looks only at the spokes that matter), and `Ring.pin` draws the path in where no
  middle fits exactly. `Level:geometry` keeps the result while he rides and after he lets go. `Level:ringNow` is what
  riding, marks, drawing, the strike, noticing and `Strike.lua` all read.
- Aiming (`Level:swing`) stops where `Ring.inMap` fails: the middle further out than `Map.EDGE - Ring.LEAST`.
- Jumping: `Jump.stretches` samples the bent path every `Jump.STEP`. `Level:ride` and the ring's colours (`Level:marks`) both
  read it, so they cannot disagree. A stretch is jumpable when only soft solids block it, of any length. `Map.lua` marks
  wooden fences and their thickets and bamboo `soft`, and `fence` with the fence's x. Two soft stretches with less than `LAND`
  (0.37 radians) of clear ground between them are one jump (`Jump.join`); a horse standing in such a gap has one behind him and
  one ahead (`Jump.split`). `level.leap` is a jump under way; `Level:fly` finishes it whatever the input. `level.jumps` and
  `level.mending` hold the count. `JUMPS`, `JUMP_BACK`, `LEAP_SPEED`, `LEAP_HEIGHT` (18), `LEAP_TALL` (56, over bamboo) and
  `LEAP_LONGEST` (0.7 s) are at the top of `ThangLongLevel.lua`.
- Barred fences: `Level:canLeap(stretch, way)` refuses any jump that lands west of a barred fence from east of it. The ride and
  `Level:marks` both ask it; `Level:barredFence` also lets the marks judge a ring while aiming, when the direction is unknown.
- `Level:stretches` caches per ring and obstacles. Code that adds, removes or moves a blocking thing must add one to
  `level.changes`. Only the horse jumps: men use their own movement.
- Sections are `Map.sections`, each starting at its `west` line. `level.section` is the one the horse has reached.
- **The roster** is `Men.ROSTER`, one line per section; cut a number there. `AMBUSHES` in the same file lists the bushes, used in
  order. `Men.places()` picks each start once from a fixed seed: of many random spots, the one furthest from the men already
  placed. It asserts if a section has no room. A test keeps them 60 px apart.
- **A man's state:** `awake` (he has noticed), `lost` (seconds of "?" left), `gone` (seconds the horse has been far), `grace`
  (before his touch hurts), `home` (middle of his patch). `Level:noticed` is also true for a man with no `section`.
  `Level:notice` refuses men ahead and men still in bushes; `Level:alert` is the circle and the blast. The distances are at the
  top of `Men.lua`.
- **`Level:touchHurts(enemy)`** is the one test for whether touch hurts (not a horseman, not in a bush, not stunned or waiting,
  noticed and out of grace). The hurt and the knife both ask it. `Level:knifeAmount` is for drawing only: the knife slides out
  over 0.15 s, timed in a weak table on the level, not on the man.
- **God mode** is the flag in `Game/Debug/GodMode.lua`, set only by the Mac Playtest menu. `Kit.hurt` skips the heart loss
  while it is on; `Kit.godSign` draws the GOD sign at the bottom left of every level with hearts.
- **Room** (`Room.lua`, `Level:room`): how far a man is from being uncatchable, below 0 meaning no ring can hold him. It is
  plain distances to walls, doors, iron, barricades, crates and every fence that will get stakes (counted only east of it),
  with a rounded cut in corners, plus `POCKETS`, a list of places found with real rings. `Level:crowds` stops drift, walk,
  lunge and pushes from going there; `Level:fleeWay` chooses where to back off to and holds it 0.6 s; `Level:comeOut`
  walks out a man who has been there 0.4 s. `Level:passing` (coming after the horse, queueing outside) exempts. After a
  change to the map, `love . test thanglongroomplaces` lists places to add to `POCKETS` (it samples every 7 px; set it to
  3 to see their shape). The real-ring test itself is `Tests/Reach.lua`.
- `Level:drift` moves unaware men with `Map.canStand` checks. Men well off the screen are moved ten times a second.
- One-way rule: every move of a man (walk, lunge, charge, push) goes through `Level:goesBack`. A man west of the horse's section is
  marked `entering` and `comeAfter` walks him in along `level.ways`. It moves him directly, without collision.
- Fort queue: `Level:admit` gives followers `admitted` (at most `FORT_GUESTS`); the rest stand at `Level:place` spots outside the
  west gate. `level.hurry` is set while nobody is inside. `Level:shutOut` is what the arrow skips.
- A hiding man has `enemy.hiding`, an entry of `level.hides` that `Art.hide` draws. It stays on the field as an empty bush.
- `level:startAt(ux, uy)` puts the horse further along and removes the men of earlier sections. Use it in tests and parts, not a bare
  `level.x`, unless the men behind are meant to follow.
- Restart points: `level.reached` survives only when the lost banner's Retry sets `retrying` (in `Kit.lua`). Any other way into the
  level starts from the breach.
- The captain's `Men.BEAT` has to pass within `BLAST` of a keg, or `CLOUD` of a pot's cloud, of every set in the courtyard. A test
  checks this.
- A keg's blast is a `Strike` made by `Strike.blast`, so its bodies work as for a lap. `Level:explode` also moves the rest of the
  set into `level.flying`; each explodes when its `time` is up. `Level:setOff` is what a shot does.
- One plate per set: `captain.broke[set]`. A cloud or blast carries its `set`; a thrown pot's cloud uses the pot itself. A blast of a
  set that has broken a plate cannot then kill him.
- `enemy.kind` is `spear`, `gun`, `pot`, `horse` or `captain`. A man with no `section` (most tests) always
  fights and has no one-way rule.
- The numbers for spears, guns, the fort queue, throwing, charging, crank gearing (`CRANK_PER_LAP`, `AIM_PER_CRANK` for
  aiming) and slowing are at the top of `ThangLongLevel.lua`; fuse, blast, cloud, flight and stagger times at the top of `Kegs.lua`.
- Tests that call `love.math.setRandomSeed` must do it after `Driver.openLevel`, which sets its own.
