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

### Before drawing

Use the [cutscene-art skill](../Skills/cutscene-art/SKILL.md): how to work, the final checks and the render commands.

### Boats in this shot

No source found shows what the Siamese river boats of 1785 looked like. Sources give river war boats
with cannon and up to 30 musketeers ([Thai armed forces before 1852](https://en.wikipedia.org/wiki/History_of_the_Thai_armed_forces_before_1852)).
The sails, hull shape and dress in the shot are guesses. An asked for no oars and no festival-barge shapes.
