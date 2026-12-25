# Generating art that matches the game

Researched on 25 December 2026. Goal: let Claude make new art that fits the game's own style, using what
Playdate games do well. Read this before making any new sprite.

## Recommendation

1. **Draw sprites as text grids, one letter per pixel,** and build them with `Tools/Art/art.py`. The result is real
   pixel art in the game's own colors, and it can be fixed by changing single letters.
2. **Follow the style rules below.** The tool checks the ones that can be measured.
3. **Look at color, gray and black-and-white together** before using anything.
4. **Use AI image generators for ideas or big backgrounds only,** then redraw or clean up the result.

## Test: five new sprites

Left: on the cannon room wall, with a white line around them. Right: on the Ball Drop background.
Top to bottom: color, gray, black and white. The first soldier is the game's own, for comparison.

![Test sprites in color, gray and black and white](images/generated-sprites.png)

Drawn over real levels, in a scratch copy of the game. **Only the exit arrow has been added to the game since.**

![Test sprites over three levels](images/generated-sprites-in-game.png)

- **Works:** pixel size, outline and colors match the art around them. The two sides can be told apart without color,
  by the hat and the round badge.
- **Needs work:** the elephant is only a little taller than the soldiers, so it should be about 1.5 times bigger.
- **Not checked by a historian or against period pictures:** the Qing uniform, the elephant's platform and the drum.
  They are drawn from general knowledge.

## The game's own style

Measured from the images the game loads.

| | What the game does |
| --- | --- |
| **People** | 13x31 (cannon rooms) and about 24x37 (Ngọc Hồi). A square head with no face |
| **Outline** | Black, 1 pixel, all the way round: 94 to 100% of the edge on soldiers, spike block and ball |
| **Colors per sprite** | 7 on the plain soldier, including black. Up to 18 on the detailed one |
| **Shading** | Flat areas with one darker tone. Light comes from the top left. No blur, no dithering |
| **Colors overall** | Muted reds, browns and greens. Yellow is saved for straw, stars and fire |
| **Angle** | People from the front or side; rooms cut open from the side |

Some art does not follow this: the cannons (69 or more colors, soft shading), the magnet and the star (no dark outline).

### Palette

Every color is already in the game's art. The letters are what the text grids use.

| Letters | Use |
| --- | --- |
| `K` | Outline |
| `E` `P` `T` | Dark cloth, hats, trousers |
| `R` `B` `G` `L` `N` | Red, blue, green and brown cloth |
| `O` `N` | Wood and its shadow |
| `M` `H` | Metal or gray skin and its shadow |
| `S` `C` `W` | Skin, cream, white |
| `Y` `A` `V` `D` | Yellow, its shadow, its light, dark straw |

The exact values are at the top of [art.py](../../Tools/Art/art.py).

## What Playdate games do

I looked at up to three official screenshots each from ten games on [play.date](https://play.date/games/), all 400x240.
"Flat" is the share of 8x8 blocks that are fully black or white; "patterned" is the share that are mostly dots or lines.

| Game | Flat | Patterned | What makes it readable |
| --- | --- | --- | --- |
| Root Bear | 53-59% | 3-5% | White characters on solid black. No outline needed |
| Fauna | 50-59% | 4-17% | Clean lines like a comic, almost no dots |
| Casual Birder | 33-64% | 12-14% | Tiny people with black outlines on an empty white floor |
| Mars After Midnight | 14-41% | 6-23% | Line patterns follow the shape of the ground; the door is the bright spot |
| Lost Your Marbles | 9-45% | 24-35% | A quiet grid of dots behind white buildings with black outlines |
| Echo Drop | 8-26% | 24-55% | The whole background is a gray dot pattern, so the solid character stands out |

Also measured: Outside Parties, Ship Happens, The Moon Is Our Friend and A Fool's Errand.

**What to copy**

1. **Patterns go behind, solid shapes go in front.** This is the clearest rule in the set.
2. **Leave empty space around the action.** An empty floor is fine.
3. **Small sprites stay flat.** Patterns only work on big areas. My first test put dots on everything and it was messy.
4. **Dark scene, light edge. Light scene, dark edge.** A black outline disappears on a dark wall.
5. **Text sits in a solid box,** often with a double border.

**What the makers say**

- A player sprite should be about 32x32 or larger, dialogue text 12 to 14 pixels tall, and letter strokes at least 2 pixels thick [1].
- Rotated or scaled sprites look better drawn in advance and cleaned up than rotated by code [1].
- Dot patterns flicker when they move by 1 pixel. Move by 2, or keep the pattern fixed to the screen [1][2].
- Lucas Pope sketches in gray, then redraws the final pixels by hand [2].
- Choose a pattern for each object by hand and keep the tones clearly apart [3].
- To lift a light object off a dark one, put a white copy behind it, moved by a pixel or two [3].
- Very small details can carry a character: Boogie Loops uses eyes that are one pixel each [4].
- Start from the silhouette, and check that it reads in gray [5].

## Ways to generate art

| Way | Good for | Problem | Verdict |
| --- | --- | --- | --- |
| **Text grid** | People, props, icons, small tiles | Slow for big scenes | **Use this** |
| **Shapes in code, saved as a text grid** | Round or large things: elephant, drum, wheels | Needs fixing by hand after | **Use this** |
| **Editing the game's own sprites** | New poses, same body with new clothes | Limited to what exists | **Use this** |
| **AI image generator** | Mood pictures, large backgrounds | Uneven pixels, blurry edges, too many colors [6] | Ideas only, or with cleanup |

If an AI image is used, the usual cleanup is to snap it to an even pixel grid and reduce it to a fixed palette [6].
Then run `art.py check` on it. I have not tried this: the generators I could reach need paid credits or a key.

## How to make a sprite

1. Decide the size from the table above, next to a soldier.
2. Write `Tools/Art/sprites/<name>.txt`. A dot is see-through, and `---` starts the next animation frame:

   ```
   ......K......
   .....KRK.....
   ....KYVYK....
   ...KYVYYYK...
   ```

3. Build and check it:

   ```bash
   python3 Tools/Art/art.py build
   ```

4. Look at it in color, gray and black and white:

   ```bash
   python3 Tools/Art/art.py preview preview.png Tools/Art/sprites/*.png
   ```

5. Fix it, then try it over a real level at 240x240 before adding it to `Resources/Images`.

The check looks for blurry edges, colors outside the palette, too many colors, a missing outline, and sprites with nothing
bright inside. It is meant for new art: several older images fail it, and they do not need changing for that reason.
It cannot tell whether a drawing is good, so always look.

## What to make first

1. **Exit arrow** for Ball Drop. Removed from Ball Drop, which only goes down. The picture is still used by other levels: `Resources/Images/shared/ExitArrow.png`, built from `Tools/Art/sprites/exit-arrow.txt`.
2. **Light outlines** for the soldier and cannon in the cannon rooms, as the
   [grayscale research](../Research/color-grayscale-and-aspect-ratios.md) suggests. `rim()` in `art.py` does this.
3. **A bigger elephant** and **enemy soldiers** for Ngọc Hồi, if the story needs them.

## Watch out

- **Do not copy Playdate art.** Use the techniques, not the drawings.
- **The repo is public and contains sprites from other companies' games:** a Kirby sheet and a SimSafari crocodile in
  `Resources/Images/unused`. The game does not load them. Consider removing them.

## Not confirmed

- How the new sprites look on the Raspberry Pi display or on a real Playdate.
- The advice on cleaning up AI images comes from search summaries, not from reading the pages.

## Sources

1. [Designing for Playdate](https://help.play.date/developer/designing-for-playdate)
2. [Lucas Pope: Working in One Bit](https://dukope.itch.io/mars-after-midnight/devlog/285964/working-in-one-bit)
3. [Matt Sephton: Playdate 1-bit illustration postmortem](https://blog.gingerbeardman.com/2021/07/30/playdate-1-bit-illustration-postmortem/)
4. [The pixel art of Boogie Loops](https://www.gamedeveloper.com/playdate-launch/creating-the-rhythmic-pixel-art-of-playdate-music-maker-boogie-loops)
5. [Grains: pixel art notes](https://grains.pages.dev/notes/pixel-art/)
6. [Gigazine: Pixel Snapper](https://www.gigazine.net/gsc_news/en/20260516-spritefusion-pixel-snapper) and
   [Hacker News discussion](https://news.ycombinator.com/item?id=50488244)
