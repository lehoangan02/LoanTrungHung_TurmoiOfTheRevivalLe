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
