local Driver = require("Tests.Driver")

return {
    { "START plays the intro and opens the first level of the story", function()
        Driver.openLevel("StartMenu")
        Driver.confirm()
        Driver.waitForLevel("ThangLong", 10)
    end },
    { "LEVELS opens the level selector", function()
        Driver.openLevel("StartMenu")
        Driver.tap("down")
        Driver.tap("down")
        Driver.confirm()
        Driver.waitForLevel("LevelSelector")
    end },
    { "CONTINUE opens the furthest level reached", function()
        local Progress = require("Game.Progress")
        local LevelEnum = require("Game.Levels.LevelEnum")
        Progress.reach(LevelEnum.BallDrop)
        Progress.reach(LevelEnum.NgocHoi) -- earlier in the story, so it changes nothing
        Progress.load()
        Driver.openLevel("StartMenu")
        Driver.tap("down")
        Driver.confirm()
        Driver.waitForLevel("BallDrop")
        Progress.reset()
    end },
}
