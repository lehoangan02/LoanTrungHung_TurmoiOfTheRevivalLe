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

## Style: still to choose together

[huashu-art-motion](https://github.com/alchaincyf/huashu-art-motion) (MIT) directs a coding agent to make videos at 1920x1080,
in many art styles. An agent read only its README and SKILL.md; nothing was installed or run. It is not a source of game
art: its output would need shrinking to 240x240 and a smaller palette, and it needs uv, ffmpeg and Playwright. Its shot
rules are worth borrowing: keep shots 2 to 6 seconds, vary the camera moves, and do not cut like a slideshow.
