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
| [Crowd.lua](../Game/Levels/ThangLong/Crowd.lua) | Where fighting men stand round the horse, and keeping apart |
| [Men.lua](../Game/Levels/ThangLong/Men.lua) | The roster table, where each man starts, drifting, noticing and forgetting |
| [Kegs.lua](../Game/Levels/ThangLong/Kegs.lua) | Lighting, breaking and flinging single kegs and pots |
| [Ring.lua](../Game/Levels/ThangLong/Ring.lua) | The path round the ring's middle: a circle, bent inwards at hard boundaries |
| [Jump.lua](../Game/Levels/ThangLong/Jump.lua) | Which stretches of a ring are blocked, and which the horse can jump |
| [Strike.lua](../Game/Levels/ThangLong/Strike.lua) | Timing and drawing of the kill |
| [Beard.lua](../Game/Levels/ThangLong/Beard.lua) | The hanging chain of points |
| [Art.lua](../Game/Levels/ThangLong/Art.lua) | All other drawing, plain shapes for now |

- After moving anything on the map, run `love . test thanglong thanglongfort thanglongguard thanglongjump thanglongjumphigh thanglongspear thanglongspacing thanglongbrush thanglongbend thanglongkegs thanglongmen thanglongroom thanglongroomplaces thanglongmodes thanglongarmor thanglongarrow`. It fails if a fighting area has room for a lap in under 25% of ring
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
  radius. Where less than `LEAST` is legal the path runs into the boundary, and that stops him. What bends it is
  `Level:hard` (walls, shut doors, for a horse or middle east of a barred fence its solids and stakes, and what is only brushed) plus
  the water and map ends in `Map.canRide`. Everything else is left to the jump.
- **The ring is its middle plus its path.** `Level:fit(aim)` puts the middle where the path round it passes through the horse
  (bisection, using `Ring.radius`, which looks only at the spokes that matter), and `Ring.pin` draws the path in where no
  middle fits exactly. Beside a wall `fit` first brings the middle in as far as `Level:closes` needs. `Level:geometry` keeps the result while he rides and after he lets go. `Level:ringNow` is what
  riding, marks, drawing, the strike, noticing and `Strike.lua` all read.
- Aiming (`Level:swing`) stops where `Ring.inMap` fails: the middle further out than `Map.EDGE - Ring.LEAST`.
- **Stopping areas** (`Map.lua`): each solid's rectangle is the drawn base of its art, and `Map.blocks` stops the horse's
  middle `Map.LONG` = `Map.DEEP` = 3 px outside it. `thanglongjumphigh` renders each kind through `Art.pieces` and compares.
  Change the art and the rectangle together.
- **Brushes:** `Level:walls` is the hard boundaries. `Level:hard` adds what the ring only brushes: anything whose stopping area
  is between `RADIUS - BRUSH` (28) and `RADIUS` from the ring's middle. So brushed things bend the path like walls, are
  never jumped and never marked. A bent path keeps `SPARE` = 1 px inside what is legal (`Ring.lua`), and `Level:ride` steps
  across a corner too thin for the marks' samples to see.
- **Walls while aiming:** `Level:settle` turns the aim to the nearest of 63 angles whose ring `Level:closes` (middle at least
  `Ring.LEAST + 0.25` from a wall, shut gate, barred fence or map end). Each angle is judged once per horse position
  (`level.settled`), and the edge of the open side is then narrowed down between two of them. `closes` also refuses a middle
  west of a barred fence the horse is east of. `level.wanted` keeps where the crank points while the ring is held off. `Level:geometry` settles too, so
  read `level.aim` after it.
- **Sliding:** where the ring moves further in a frame than the crank swung it, `Level:slide` makes the drawn ring take `SLIDE`
  (0.18 s) to get there. Only drawing reads it (`Level:ringDrawn`); riding uses `ringNow` and ends the slide.
- Jumping: `Jump.stretches` samples the bent path every `Jump.STEP`. `Level:ride`, `Level:marks` and `Level:stopAt` all read it,
  so they cannot disagree. A stretch can be jumped (`can`) when only soft solids and `Map.HIGH` kinds (`cuma`, `boulder`,
  `crate`, `barricade`) block it, of any length; `cost` is 2 with any of the latter. `Map.lua` marks what is soft. Jumpable
  stretches with less than `LAND` (0.37 radians) of clear ground between them are one jump (`Jump.join`), at the higher cost;
  a horse standing in such a gap has one behind him and one ahead (`Jump.split`). `level.leap` is a jump under way;
  `Level:fly` finishes it whatever the input. `level.jumps` and `level.mending` hold the count. `JUMPS`, `JUMP_BACK`,
  `LEAP_SPEED`, `LEAP_HEIGHT` (18), `LEAP_BAMBOO` (30, a one-jump leap with bamboo), `LEAP_TALL` (45, any leap for two jumps) and `LEAP_LONGEST` (0.7 s) are at the
  top of `ThangLongLevel.lua`.
- Drawing: `Level:ringMarks` gives the colors, the crosses (`stops`) and the faded part (`lost`). While aiming, colors count
  jumps from the nearest, and a cross goes only on a stop that has no color.
- Barred fences: `Level:canLeap(stretch, way)` refuses any jump that lands west of a barred fence from east of it. The ride and
  `Level:marks` both ask it; `Level:barredFence` also lets the marks judge a ring while aiming, when the direction is unknown.
- `Level:stretches` caches per ring and obstacles. Code that adds, removes or moves a blocking thing must add one to
  `level.changes`. Only the horse jumps: men use their own movement.
- Sections are `Map.sections`, each starting at its `west` line. `level.section` is the one the horse has reached.
- **The roster** (Medium and Hard) is `Men.ROSTER`, one line per section; cut a number there. `AMBUSHES` in the same file lists the bushes, used in
  order. `Men.places()` picks each start once from a fixed seed: of many random spots, the one furthest from the men already
  placed. It asserts if a section has no room. A test keeps them 60 px apart.
- **A man's state:** `awake` (he has noticed), `lost` (seconds of "?" left), `gone` (seconds the horse has been far), `grace`
  (before his touch hurts), `home` (middle of his patch). `Level:noticed` is also true for a man with no `section`.
  `Level:notice` refuses men ahead and men still in bushes; `Level:alert` is the circle and the blast. The distances are at the
  top of `Men.lua`.
- **Spacing** (`Crowd.lua`): `Level:spread` puts men on foot in a grid (`level.grid`) and pushes near neighbours apart
  (13 px for unaware men, `SPACE` for fighting ones). `Level:jostles` stops `walk`, `followWay` and `fleeWay` stepping into
  another fighter's space. Every 0.3 s each fighting man gets a `bearing` from the horse and up to `ENGAGED` spearmen get
  `engaged`; `Level:post` is where `approach` takes him. A man snagged for 0.6 s takes the way round (`enemy.detour`).
  `thanglongspacing` checks that no three stay within 30 px for 2 s.
- **Dash:** `Level:moveSpearman` and `Level:dash`; numbers at the top of `ThangLongLevel.lua`. The dash and spear reach 58 px
  and he starts from 54 at most. Within 47 px he dashes `DASH_SHORT` short of where he aimed. `Art.weapon` names what a man's
  hands show, and `Art.dash` draws the dust from `enemy.dust`.
- **`Level:touchHurts(enemy)`** is the one test for whether touch hurts (not a horseman, not in a bush, not stunned or waiting,
  noticed and out of grace). The hurt and the weapon (lowered spear or knife) both ask it. `Level:knifeAmount` is for drawing only: it slides out
  over 0.15 s, timed in a weak table on the level, not on the man.
- **Modes** (design: [how hard a ride](../Documents/Design/thang-long.md#how-hard-a-ride)). `Game/Levels/Modes.lua` holds the
  three keys and the saved choice (`mode.txt`, apart from `progress.txt` so a new game keeps it). A level offers them with a
  `modes` table, `self:equip()` in `reset()` and `menCount(key)`; only Thăng Long does. `Kit.load` shows
  `Game/UI/ModeScreenUI.lua` unless `retrying`, `keepMode` (set by the pause menu's Restart level) or `Modes.force` (tests,
  practice starts). Its controls are the level list's, with plain `HoldTextButton`s. `Kit.pick` then calls `start()` and sets `holdOver`, which stops a button already held from riding.
- **Armor** is in `Kit.lua`: `armor`, `maxArmor`, `returns` (nil is unlimited), `wait`/`waitFor` for the plate coming back,
  `sparked`. `Kit.heart` and `Kit.plate` draw them. Levels without `modes` have `armor == nil`.
- **Easy's men** are `Men.places(Men.EASY)`: the 60 places, less the last placed of each kind named per section.
- **Arrow:** `Level:moveArrow` (in `step`, so pause freezes it) keeps `level.guide`; `Level:arrow` only draws. Numbers are
  `Level.ARROW`.
- **Charge:** `Level:moveHorseman` fixes `heading`, `facing` and `mark` as he rears, then runs `mark + CHARGE_PAST` (45) px
  at `CHARGE_SPEED`.
- **God mode** is the flag in `Game/Debug/GodMode.lua`, set only by the Mac Playtest menu. `Kit.hurt` skips the plate or heart loss
  while it is on; `Kit.godSign` draws the GOD sign at the bottom left of every level with hearts.
- **Room** (`Room.lua`, `Level:room`): how far a man is from being uncatchable, below 0 meaning no ring can hold him. It is
  plain distances to walls, doors, iron, barricades, crates and every fence that will get stakes (counted only east of it),
  with a rounded cut in corners, plus `POCKETS`, a list of places found with real rings (empty today). `Level:crowds` stops drift, walk,
  dash and pushes from going there; `Level:fleeWay` chooses where to back off to and holds it 0.6 s; `Level:comeOut`
  walks out a man who has been there 0.4 s. `Level:passing` (coming after the horse, queueing outside) exempts. After a
  change to the map, `love . test thanglongroomplaces` lists places to add to `POCKETS` (it samples every 7 px; set it to
  3 to see their shape). The real-ring test itself is `Tests/Reach.lua`.
- `Level:drift` moves unaware men with `Map.canStand` checks. Men well off the screen are moved ten times a second.
- One-way rule: every move of a man (walk, dash, charge, push) goes through `Level:goesBack`. A man west of the horse's section is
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
