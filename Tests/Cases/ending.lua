local Driver = require("Tests.Driver")

return {
    { "F turns the pages, and after the last one the game ends at the menu", function()
        Driver.openLevel("Ending")
        local level = Driver.level("Ending")
        assert(level.PAGES == 14, "six pages of flags and eight of the gunboat")
        for page = 2, level.PAGES do
            Driver.wait(0.4)
            Driver.tap("f")
            assert(level.page == page, "page " .. level.page .. " instead of " .. page)
        end
        Driver.wait(0.4)
        Driver.tap("f")
        assert(level.isWon, "no end")
        Driver.wait(2.5)
        Driver.confirm()
        Driver.waitForLevel("StartMenu")
    end },
    { "the pages also turn by themselves, and all of them draw", function()
        Driver.openLevel("Ending")
        local level = Driver.level("Ending")
        Driver.waitUntil("the end", 70, function() return level.isWon end)
    end },
}
