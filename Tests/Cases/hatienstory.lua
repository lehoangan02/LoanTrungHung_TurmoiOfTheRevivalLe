local Driver = require("Tests.Driver")

return {
    { "F goes through every line and into the level", function()
        Driver.openLevel("HaTienStory")
        local lines = require("Game.Levels.HaTienStory.Lines")
        for _ = 1, #lines * 2 + 2 do
            if Driver.levelName() ~= "HaTienStory" then break end
            Driver.tap("f")
            Driver.wait(0.2)
        end
        Driver.waitForLevel("PhucAnhEscape")
    end },
    { "holding F skips to the level", function()
        Driver.openLevel("HaTienStory")
        Driver.wait(0.5)
        Driver.hold("f")
        Driver.waitForLevel("PhucAnhEscape")
    end },
    { "every picture the lines name is there", function()
        for _, line in ipairs(require("Game.Levels.HaTienStory.Lines")) do
            local last = string.format("Resources/Images/levels/hatien_story/%s_%03d.jpg", line.clip, line.frames)
            assert(love.filesystem.getInfo(last), "missing " .. last)
        end
    end },
}
