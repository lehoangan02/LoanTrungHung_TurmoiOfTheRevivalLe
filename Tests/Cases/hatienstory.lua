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
    { "A goes back a line, and stops at the first", function()
        Driver.openLevel("HaTienStory")
        local level = Driver.level("HaTienStory")
        level.line, level.lineTime = 3, 1000
        Driver.tap("a")
        assert(level.line == 2, "on line " .. level.line)
        assert(level:typed(), "the words should already be there")
        Driver.tap("left")
        Driver.tap("a")
        assert(level.line == 1, "on line " .. level.line)
    end },
    { "holding F skips to the level", function()
        Driver.openLevel("HaTienStory")
        Driver.wait(0.5)
        Driver.hold("f")
        Driver.waitForLevel("PhucAnhEscape")
    end },
    { "the picture is at least as sharp as the window draws it", function()
        for _, size in ipairs({ 720, 960 }) do
            love.window.setMode(size, size, { highdpi = true, vsync = 0 })
            love.resize(size, size)
            Driver.openLevel("HaTienStory")
            Driver.draw()
            local drawn = size * love.graphics.getDPIScale()
            local made = Driver.level("HaTienStory"):picture():getWidth()
            assert(made >= math.min(drawn, 1920), size .. " window draws " .. drawn .. " wide from " .. made)
        end
        love.window.setMode(BASE_W, BASE_H, { vsync = 0 })
        love.resize(BASE_W, BASE_H)
    end },
    { "no picture draws black", function()
        local canvas, seen = love.graphics.newCanvas(96, 54), {}
        for _, line in ipairs(require("Game.Levels.HaTienStory.Lines")) do
            for _, size in ipairs({ "small", "hd" }) do
                local file = "Resources/Images/levels/hatien_story/" .. size .. "/" .. line.clip .. ".ogv"
                if not seen[file] then
                    seen[file] = true
                    local video = love.graphics.newVideo(file, { audio = false })
                    video:play()
                    love.graphics.setCanvas(canvas)
                    for _ = 1, 6 do -- a video hands over its first frame after a few draws, as in the game
                        love.timer.sleep(0.02)
                        love.graphics.clear(0, 0, 0, 1)
                        love.graphics.setColor(1, 1, 1, 1)
                        love.graphics.draw(video, 0, 0, 0, 96 / video:getWidth(), 54 / video:getHeight())
                    end
                    love.graphics.setCanvas()
                    video:pause()
                    local data, brightest = canvas:newImageData(), 0
                    for x = 0, 95, 8 do
                        for y = 0, 53, 6 do
                            local r, g, b = data:getPixel(x, y)
                            brightest = math.max(brightest, r, g, b)
                        end
                    end
                    assert(brightest > 0.2, size .. "/" .. line.clip .. " draws black")
                end
            end
        end
    end },
    { "every picture the lines name is there", function()
        for _, line in ipairs(require("Game.Levels.HaTienStory.Lines")) do
            for _, size in ipairs({ "hd", "small" }) do
                local file = string.format("Resources/Images/levels/hatien_story/%s/%s.ogv", size, line.clip)
                assert(love.filesystem.getInfo(file), "missing " .. file)
            end
        end
    end },
}
