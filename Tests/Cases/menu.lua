local Driver = require("Tests.Driver")

return {
    { "START plays the intro and opens Ngoc Hoi", function()
        Driver.openLevel("StartMenu")
        Driver.confirm()
        Driver.waitForLevel("NgocHoi", 10)
    end },
    { "LEVELS opens the level selector", function()
        Driver.openLevel("StartMenu")
        Driver.tap("down")
        Driver.tap("down")
        Driver.confirm()
        Driver.waitForLevel("LevelSelector")
    end },
}
