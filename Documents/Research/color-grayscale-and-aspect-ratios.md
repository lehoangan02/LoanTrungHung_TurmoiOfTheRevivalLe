# Color art that works in grayscale, and several aspect ratios

Researched on 25 December 2026. Goal: keep the game in color, have it read well in grayscale and on a
black-and-white screen like the Playdate's, and fill screens of different shapes.

## Recommendation

1. **Choose brightness first, color second.** Anything the player must see needs at least 3:1 contrast
   with what is behind it. If it passes that, it works in color and in grayscale.
2. **Outline characters and important objects.** Light outline on dark rooms, dark outline on light scenes.
   This is the cheapest fix for the art we already have.
3. **Never use color as the only signal.** Add a shape, symbol, pattern or brightness difference.
4. **Keep 240x240 as the safe area and show more scenery around it on wider screens.** Do not stretch,
   and do not move gameplay outside the square.
5. **Treat black and white as its own version of the art,** not an automatic filter. The Playdate would also
   need a separate port, because LÖVE does not run on it.

## Where the game stands today

Top: now. Middle: grayscale. Bottom: automatic conversion to black and white (4x4 Bayer dither).

![Six screens in color, grayscale and black and white](images/current-screens.png)

| What | Contrast | Verdict |
| --- | --- | --- |
| Soldier against the lower cannon room | 1.1:1 | Too low |
| Lower cannon against the room | 1.1:1 | Too low |
| Broken cannon against the upper room | 1.1:1 | Too low |
| Cannonball against the lower room | 1.4:1 | Too low |
| Siege tower against the fort scene | 1.7:1 | Too low |
| Magnet, red half against blue half | 1.8:1 | Too low: the halves look nearly the same in gray |

These compare the typical (median) brightness of each image, so treat them as a guide.

- **Already good:** the menu buttons, the ball, the Ngọc Hồi tower and its black outlines.
- **Needs work first:** the two cannon rooms, then the fort scene.
- The automatic black-and-white version is noisy everywhere, which matches Playdate's own warning about it.

### Two fixes tried on the cannon room

Top: now. Middle: light outline only. Bottom: lighter wall with a dark outline.

![Cannon room fixes in color, grayscale and black and white](images/cannon-room-fixes.png)

- **Light outline:** the outline is 9.8:1 against the wall, and nothing else changes. Keeps the dark mood.
- **Lighter wall:** the soldier goes from 1.1:1 to 4.2:1. Clearest result, but it changes the mood.

These are mockups. The game's art has not been changed.

## Color that survives grayscale

**The rules**

- Web accessibility rules (WCAG) ask for **3:1** contrast for meaningful graphics and controls [1], and 4.5:1 for normal text.
  They are written for the web, but they make a useful target here.
- Brightness is not an even mix of red, green and blue. Green counts most and blue least:
  `0.2126 R + 0.7152 G + 0.0722 B`, on linear values. That is why red and blue can look so alike in gray.
- Color must not be the only way to tell things apart [2][3]. Game guidelines suggest text, symbols, patterns or shapes as well [3].

**How to work**

1. Sketch in 3 or 4 grays: background, middle, character, highlight.
2. Give backgrounds a narrow brightness range and save the extremes for things that matter.
3. Add color without changing the brightness.
4. Check in grayscale often, at the real 240x240 size.

**Tools**

| Tool | Use |
| --- | --- |
| Aseprite, top layer filled with black and set to *Color* blend mode | Turn the grayscale view on and off without touching the art [4] |
| [Grayscale Preview](https://hitsuji-baah.itch.io/aseprite-grayscale-preview) extension | The same, as a toggle |
| Aseprite *Sprite > Color Mode > Indexed* | Convert to a small palette with ordered (Bayer) dithering [5] |
| [Lospec palettes](https://lospec.com/palette-list) | Ready-made limited palettes |
| [Color Oracle](https://colororacle.org) | Preview color blindness; recommended by the game guidelines [3] |
| `love . shot <part>` | Save a real game screen to check |

## Black and white, like the Playdate

The Playdate screen is **400x240 and pure black or white**: no grays and no backlight [6].

- **Automatic conversion looks noisy.** Playdate advises cleaning it up by hand [6]. Lucas Pope (*Mars After Midnight*)
  drops automatic rendering too: he sketches in gray, then draws the final black-and-white image by hand [7].
- **Outlines matter most.** Pope calls clean outlines the key to readability in *Return of the Obra Dinn* [7].
- **Dithering flickers when it moves.** A 2x2 checkerboard moved by 1 pixel flips every pixel [6].
  Move in steps of 2 pixels, or keep the pattern fixed to the screen [6][8].
- **Sizes** [6]: characters about 32x32 or larger, dialogue text 12 to 14 pixels tall, no text under 8 pixels, lines at least 2 pixels thick.
  Our soldier is a similar height but much narrower.
- **The crank fits.** Playdate has one, and our levels already use one. It also asks for a button alternative [6], which J and K give us.

**Porting:** LÖVE games do not run on Playdate, which has its own SDK (also Lua).
[Playbit](https://github.com/GamesRightMeow/playbit) lets one codebase run on both, but it is unfinished, and it works by
copying the Playdate API inside LÖVE. Our game would have to be rewritten against that API. Physics would also need
replacing, since the levels use LÖVE's built-in physics.

## Several aspect ratios

Ways to handle a screen that is a different shape:

| Approach | Result | For us |
| --- | --- | --- |
| Stretch | Fills the screen, distorts the art | No |
| Bars (what we do now) | Always correct, wastes space | Good fallback |
| Crop | Fills the screen, hides the edges | No: would hide gameplay |
| **Expand** | Same scale, shows more of the scene | **Best fit** |

Godot's guide recommends expanding for games that support many screen shapes, and whole-number scaling for pixel art,
so every pixel stays the same size [9]. A SpriteKit developer describes the matching design rule: keep the action in a
fixed safe area and let only the background fill the rest [10].

Our game is 240 tall, the same as the Playdate, so the extra space is mostly at the sides:

| Screen | Whole-number scale | Visible area | Filled by today's square |
| --- | --- | --- | --- |
| Our Pi display, 240x240 | 1x | 240x240 | 100% |
| Playdate, 400x240 | 1x | 400x240 | 60% |
| Steam Deck, 1280x800 | 3x | 426x266 | 62% |
| Full HD, 1920x1080 | 4x | 480x270 | 56% |
| iPad, 1024x768 | 3x | 341x256 | 75% |
| Phone, 2340x1080 | 4x | 585x270 | 46% |

**Backgrounds about 480x270 would cover most screens.** Wider ones can keep small bars.

**Libraries:** [shove](https://github.com/Oval-Tutu/shove) and [push](https://github.com/Ulydev/push) both do whole-number
scaling and mouse conversion, but their guides only describe a fixed game size, not showing more of the scene.
We already have `Game/Custom/ResizeWindowTransform.lua`, so extending it is simpler than adding a library.

**What would change in our code**

1. `ResizeWindowTransform`: use whole-number scales, and also return the visible width and height.
2. `GameManager:draw`: draw the yellow border only outside the visible area, not outside the square.
3. Each level: draw a wider background. The cannon rooms already sit on black, so they need little.
   The menu and the fort need wider art. Check that things entering from the side start outside the wider view.
4. Star counter: anchor it to the screen edge. Menus and banners can stay centered.

## Suggested order

1. Outline the soldier, cannons and cannonball in the two cannon rooms.
2. Give the magnet halves a brightness difference or a symbol.
3. Add whole-number scaling and the wider view, and try it on one level (Ngọc Hồi).
4. Widen the other backgrounds.
5. Decide on a Playdate version only after the game reads well in grayscale.

## Not confirmed

- How any of this looks on a real Playdate or on our Raspberry Pi display. Playdate says to check contrast on the device [6].
- Whether shove and push are still actively maintained: their pages did not show a date.
- The Aseprite tips [4][5] and the Playbit details come from search summaries, not from reading the full pages.

## Sources

1. [WCAG: non-text contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)
2. [WCAG: use of color](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html)
3. [Game Accessibility Guidelines: color alone](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-fixed-colour-alone/)
4. [Aseprite forum: grayscale previews](https://community.aseprite.org/t/grayscale-previews-to-help-artist-learn-values-contrast/15402)
5. [Aseprite: ChangePixelFormat dithering options](https://www.aseprite.org/api/command/ChangePixelFormat)
6. [Designing for Playdate](https://help.play.date/developer/designing-for-playdate)
7. [Lucas Pope: Working in One Bit](https://dukope.itch.io/mars-after-midnight/devlog/285964/working-in-one-bit)
8. [Playdate forum: dithering and flashing](https://devforum.play.date/t/an-exploration-of-dithering-and-flashing/10272)
9. [Godot: multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
10. [Multiple aspect ratios in SpriteKit games](https://dev.to/johansteen/multiple-aspect-ratios-and-resolutions-in-spritekit-games-5951)
