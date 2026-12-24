# Testing one part of the game

Run these from the repo folder. They all skip menus and loading screens.

| Command | What it does |
| --- | --- |
| `love . play balldrop-end` | Opens the game at that part, ready to play |
| `love . test` | Runs every automatic test, faster than real time |
| `love . test blastfort pause` | Runs only those test files |
| `love . shot blastfort-win` | Saves a picture of that part and prints where |
| `love . shot ngochoi 5` | The same, 5 seconds later |
| `love . help` | Lists every part |

`love . test` exits with 0 when everything passes and 1 when something fails.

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

A new level also needs a line in `Driver.levelModules`.
