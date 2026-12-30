# Testing one part of the game

Run these from the repo folder. They all skip menus and loading screens. `love . play thanglong` still asks Easy, Medium or
Hard; other Thăng Long parts and pictures take the mode chosen last. Tests open on Medium.

| Command | What it does |
| --- | --- |
| `love . play balldrop-end` | Opens the game at that part, ready to play |
| `love . test` | Runs every automatic test, faster than real time |
| `love . test blastfort pause` | Runs only those test files |
| `love . shot blastfort-win` | Saves a picture of that part and prints where |
| `love . shot ngochoi 5` | The same, 5 seconds later |
| `love . review-story` | Saves every line of the talk before Hà Tiên as the Mac window shows it |
| `love . help` | Lists every part |

Every command except `play` is silent. Add `--sound` at the end to hear it, only when working on the sound itself:
`love . test musicgroove --sound`.

`love . test` exits with 0 when everything passes and 1 when something fails.

## Playtest menu on the Mac

When the game runs from the repo folder, the Mac menu bar has a **Playtest** menu: **Pick a Level** starts a level, and
**Pick a Sublevel** opens any part of it. It does not change your saved progress. The mode you choose for
Thăng Long is remembered.

**God Mode** keeps every heart, and every plate of armor, in the levels that have them while it is ticked. It is off each time the game starts and is never saved.

**View ▸ Level Map** opens a window with the whole map of Thăng Long, its places numbered, and the horse and soldiers
where they are at that moment. It opens with the whole map in view. Move and zoom as in View Flow, below. Pick it again to draw it afresh. A level gets one by
having an `overview` function.

**View ▸ View Flow** opens a second window with a chart of the whole game: menus, levels, sub-levels and cutscenes.
Drag to move around. Scroll, pinch or press + and - to zoom; 0 goes back to normal size, and zooming
out stops when everything is in view. It is drawn as vectors,
so it stays sharp at any zoom. Level order, sub-levels and planned cutscene cards are read from the game and
[the story](../Documents/Design/story.md) each time it opens. The stages inside a level and the cutscenes already
in the game are listed by hand in [Flowchart.lua](../Game/Debug/Flowchart.lua): update them when one changes.

**View ▸ Font** switches all the game's text between Itim, the usual font, and Geo, the old pixel font, for trying
text on a small screen. The title on the start menu keeps its own lettering. The choice is remembered for runs that
have this menu; `love . test` and `love . shot` keep Itim. Geo has no Vietnamese letters, so those are drawn in Itim.

## Adding a part

Add a line to [Parts.lua](Parts.lua) with a name and its level. Give it a `setup` function if it
should start somewhere other than the beginning of the level.

## Adding a test

Add a case to a file in [Cases](Cases), or create a new file there; `love . test` finds it by itself.
A test plays the real game with simulated keys, using [Driver.lua](Driver.lua):

```lua
{ "missing loses", function()
    Driver.openLevel("TowerBlastFort")
    Driver.wait(5)
    Driver.tap("f")
    Driver.waitUntil("the lost banner", 10, function() return Driver.level("TowerBlastFort").isLost end)
end },
```
