# How to make cutscenes in LÖVE

Three ways, all used in this game.

| Way | Good for | Example |
| --- | --- | --- |
| **A list of pages**: one draw function per page, each given the seconds it has been showing | Storyboards and slides | [EndingLevel.lua](../../Game/Levels/Ending/EndingLevel.lua) |
| **Scenes on a beat**: each scene has `start`, `update(dt, beat)` and `draw` | Anything timed to music | [Scenes/List.lua](../../Game/Levels/MusicGroove/Scenes/List.lua) |
| **Stages inside a level**: a timer, and the camera zooming or moving | A moment between two parts of play | [NgocHoi.lua](../../Game/Levels/NgocHoi/NgocHoi.lua) |

- **Move with time, not frames:** `local k = math.min(1, t / seconds)`, then `from + (to - from) * k`. For a soft stop use
  `1 - (1 - k) ^ 3`.
- **Zoom on a point:** `translate(screenCentre)`, `scale(zoom)`, `translate(-point)`.
- **Let the player move on,** but ignore the button for the first 0.3 s of a page, so one press cannot skip two.
- **Keep sound on the same clock** as the pictures, so a pause stops both.

## Style

The chosen look is in [story.md](../../Documents/Design/story.md#cutscene-style), with research in
[dong-ho.md](../../Documents/Research/vietnamese-art/dong-ho.md). An earlier 240x240 still is drawn by
[cutscene_card.py](../../Tools/Drafts/cutscene_card.py).

### The 1920x1080 shot

[huashu-art-motion](https://github.com/alchaincyf/huashu-art-motion) (MIT, checked at commit c781d1a) draws every frame as
HTML canvas code, renders it with headless Chromium through Playwright and encodes with ffmpeg. The Hà Tiên scene and the
script that runs it are in [hatien_film](../../Tools/Drafts/hatien_film/render.sh); their repo (154 MB) is not copied into
ours. `render.sh` takes the path of a checkout. The video it writes is not committed.

Its method, briefly:

- **Scene:** `scenes/<id>.js` registers `draw(c, lt, t)`; `eras_<film>.js` lists the shots. The same time always gives the
  same frame.
- **Look:** study at least three originals, name the signature traits, and imitate the physical process (here colour blocks,
  then the key block, on shell paper) rather than adding noise to flat shapes.
- **Motion:** one main action and two to four small loops per shot; shots of 2 to 6 seconds; vary the camera.
- **Check:** `qa.py` measures determinism, moving area, frozen frames, jumps and clipped text. The redrawn shot is
  deterministic with no clipped text. It reports 56 jumps because the figures move in steps, every second or third frame,
  over a nearly still picture. Watch at normal speed.
- **Caution:** its author says delivered films should use generated images for people, not code-drawn figures, apart from
  flat styles. Judge our figures with that in mind.
- **Before a new direction:** it asks to show three compositions first. That was done for the Hà Tiên shot, and the
  river crossing was chosen.

### The dialog player

[build.py](../../Tools/Drafts/hatien_dialog/build.py) makes `player.html` (not committed, 13 MB) from the lines in
[hatien-dialog.md](../../Documents/Design/hatien-dialog.md), so edit the words there and rebuild. Each line is `**Who:** text`;
an HTML comment before it sets the map (`map region N`, `map battle N`) or `picture`. The maps are `region.js` and
`battle.js` in the same folder, built with the `battle-map` plugin; the player hides everything but the map and drives its
clock. The large map downloads Natural Earth data (about 22 MB) into the system temporary folder, then keeps `build/geo.js`.
Run `hatien_film/render.sh` first: the last screen plays that video. Moving this into the game waits on the 240x240 decision.

The carrier walks across the shot. A planted foot holds its place on the river bed, and the stride is worked
out from the walking speed, so feet do not slide. The player crops its two portraits from the frame at 5.4 s:
move those crops when the walk moves.

The court picture follows the Thai royal painting. A near pillar on the left covers part of the
hanging lamp, the king and the throne. The lamp is one ornate tiered piece with a soft glow, not an umbrella or
separate white shapes.
Nguyễn Ánh sits cross-legged in a blue dragon robe with wide sleeves joined in front over their hands, and orange trousers. The rough is
drawn by `Tools/Drafts/hatien_dialog/court.py`.
`court.py` writes a still and an 8 second loop (the lamp glows, Ánh bows his head). It draws on four sheets (hall, Ánh's
body, his head, near pillars) and puts the print speckle on each sheet, so the speckle moves with what moves. Neither Ánh
nor the king smiles. Every bowing man has a neck between head and collar, and every pillar stands on the floor. The title
box reads 望閣, Vọng Các, the old Vietnamese name of Bangkok. Ánh's hair is black and wrapped because he was 22; the
painting of 1887 shows the seated man grey.

The maps carry a key for their symbols. `build.py` patches the battle-map engine for the player: larger blocks,
a cannon on artillery, units that grow in and shrink out, and a steady pace on routes marked `lin`.

A picture opens with one quick fade, about a third of a second. Slow or dropping colour blocks are nauseating. The
gaps in the ink move with the figure they are printed on.

Nguyễn Ánh's clothes are never torn or patched.

The shot carries no caption: the cutscene line belongs to the game, which draws it itself.

### The talk in the game

`Game/Levels/HaTienStory` shows it: a 240x135 picture, the words under it. It is Hà Tiên's `intro` in `LevelList`, so it
plays when coming to the level and not on Retry. The pictures are Ogg Theora videos, the only kind LÖVE plays:
`hd/` is 1920x1080 and is scaled to the window, `small/` is for the 240x240 screen. Homebrew's ffmpeg cannot write
Theora; the one inside the `imageio-ffmpeg` Python package can, so `export_game.py` uses that. A video holding a
single stored picture, as a map that never moves would be, draws black, so maps get a key picture every half second. After changing the lines, maps or films, run `build.py` and then
`export_game.py` in `Tools/Drafts/hatien_dialog`; it writes `Lines.lua` and the videos, and changes nothing if map names
overlap or blink. The game's map takes in more latitude than the page's (16:9, no cut edges) and uses much larger names.
Where names would collide,
the less important one fades out.

### Before drawing

Use the [cutscene-art skill](../Skills/cutscene-art/SKILL.md): how to work, the final checks and the render commands.

### Boats in this shot

No source found shows what the Siamese river boats of 1785 looked like. Sources give river war boats
with cannon and up to 30 musketeers ([Thai armed forces before 1852](https://en.wikipedia.org/wiki/History_of_the_Thai_armed_forces_before_1852)).
The sails, hull shape and dress in the shot are guesses. An asked for no oars and no festival-barge shapes.
