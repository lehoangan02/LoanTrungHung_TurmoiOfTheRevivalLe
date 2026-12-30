-- Easy, Medium and Hard: the screen that asks, what each mode gives, and what is remembered
local Driver = require("Tests.Driver")
local InputManager = require("Game.Input.InputManager")
local LevelEnum = require("Game.Levels.LevelEnum")
local Modes = require("Game.Levels.Modes")
local Men = require("Game.Levels.ThangLong.Men")

-- As a player gets it, with nothing saved unless `saved`
local function ask(saved)
    love.filesystem.remove(Modes.file)
    if saved then Modes.save(saved) end
    Driver.openLevel("ThangLong", true, "ask")
    local level = Driver.level("ThangLong")
    Driver.wait(0.1)
    assert(level.choosing, "no mode screen")
    return level
end

local function picked(level)
    return level.choosing.rows[level.choosing.selected].key
end

local function hold(key, seconds)
    Driver.hold(key)
    Driver.wait(seconds or 1.2)
    Driver.release(key)
    Driver.wait(0.1)
end

local function counts(level)
    local sections = {}
    for _, man in ipairs(level.enemies) do sections[man.section] = (sections[man.section] or 0) + 1 end
    return table.concat(sections, " ")
end

return {
    { "tests never write over the player's chosen mode", function()
        assert(Modes.file ~= "mode.txt", "the tests use the player's file")
    end },
    { "Medium the first time, then the one chosen last, and a new game does not forget it", function()
        local level = ask()
        assert(picked(level) == "medium", "not on Medium: " .. tostring(picked(level)))
        Driver.tap("up")
        assert(picked(level) == "easy", "up did not move")
        hold("j")
        assert(not level.choosing and level.mode == "easy", "J did not confirm")
        assert(Modes.load() == "easy", "not saved")
        require("Game.Progress").reset()
        Driver.openLevel("ThangLong", true, "ask")
        Driver.wait(0.1)
        assert(picked(level) == "easy", "not on the last choice")
    end },
    { "a missing or damaged file gives Medium", function()
        love.filesystem.remove(Modes.file)
        assert(Modes.load() == "medium", "missing")
        for _, text in ipairs({ "", "nonsense", "3 1", "\0\255\1", "easy hard", "EASY" }) do
            love.filesystem.write(Modes.file, text)
            assert(Modes.load() == "medium", "from " .. text)
        end
        love.filesystem.write(Modes.file, "hard\n")
        assert(Modes.load() == "hard", "a line end")
        Modes.save("nonsense")
        assert(Modes.load() == "hard", "saved nonsense")
    end },
    { "it works like the level list: arrows and knob clicks choose, stopping at both ends, and only J confirms", function()
        local level = ask()
        for _, pair in ipairs({ { "down", "hard" }, { "left", "medium" }, { "right", "hard" }, { "up", "medium" } }) do
            Driver.tap(pair[1])
            assert(picked(level) == pair[2], pair[1] .. " gave " .. tostring(picked(level)))
        end
        local function click(way, times)
            local real = InputManager[way]
            InputManager[way] = function() return true end
            for _ = 1, times do Driver.step() end
            InputManager[way] = real
        end
        click("isEventKY040RightTurned", 1)
        assert(picked(level) == "hard", "one click right: " .. tostring(picked(level)))
        click("isEventKY040LeftTurned", 6)
        assert(picked(level) == "easy", "past the top")
        for _, key in ipairs({ "f", "k" }) do
            hold(key, 2)
            assert(level.choosing and picked(level) == "easy", key .. " did something")
        end
        click("isEventKY040RightTurned", 6)
        assert(picked(level) == nil, "the last is the way back")
    end },
    { "the last button goes back to the level list, and saves nothing", function()
        local level = ask("easy")
        for _ = 1, 3 do Driver.tap("down") end
        hold("j")
        Driver.waitForLevel("LevelSelector")
        assert(Modes.load() == "easy", "saved " .. Modes.load())
    end },
    { "J already held confirms nothing, and a button held while confirming does not ride", function()
        love.filesystem.remove(Modes.file)
        Driver.openLevel("ThangLong", true, "ask") -- openLevel lets every key go, so press after
        local level = Driver.level("ThangLong")
        Driver.hold("j")
        level.choosing = require("Game.UI.ModeScreenUI").new(level, function(key) level:pick(key) end)
        Driver.wait(3)
        assert(level.choosing, "confirmed by itself")
        Driver.release("j")
        Driver.wait(0.1)
        Driver.hold("f")
        Driver.hold("j")
        Driver.waitUntil("the choice", 2, function() return not level.choosing end)
        level.enemies = {}
        local x, y = level.x, level.y
        Driver.wait(1)
        assert(not level.riding and level.x == x and level.y == y, "it rode")
        Driver.release("j")
        Driver.release("f")
        Driver.wait(0.1)
        Driver.hold("f")
        Driver.wait(0.1)
        assert(level.riding, "cannot ride after letting go")
        Driver.release("f")
    end },
    { "it is shown from the level list and from Continue, with J still held", function()
        for _, from in ipairs({ "LevelSelector", "StartMenu" }) do
            love.filesystem.remove(Modes.file)
            require("Game.Progress").reach(LevelEnum.ThangLong)
            Driver.openLevel(from)
            if from == "StartMenu" then Driver.tap("down") end
            Driver.hold("j")
            Driver.waitForLevel("ThangLong")
            Driver.wait(2)
            local level = Driver.level("ThangLong")
            assert(level.choosing and picked(level) == "medium", "from " .. from)
            Driver.release("j")
        end
    end },
    { "each mode gives its own men, hearts and armor", function()
        for key, want in pairs({
            easy = { men = 45, sections = "5 10 6 6 10 8", hearts = 5, armor = 3, returns = 2 },
            medium = { men = 60, sections = "6 14 8 8 13 11", hearts = 5, armor = 1 },
            hard = { men = 60, sections = "6 14 8 8 13 11", hearts = 3, armor = 0 },
        }) do
            Driver.openLevel("ThangLong", true, key)
            local level = Driver.level("ThangLong")
            assert(not level.choosing and level.mode == key, key .. " did not open")
            assert(level:left() == want.men and level:menCount(key) == want.men, key .. ": " .. level:left() .. " men")
            assert(counts(level) == want.sections, key .. ": " .. counts(level))
            assert(level.hearts == want.hearts and level.armor == want.armor and level.returns == want.returns,
                key .. ": " .. level.hearts .. " hearts, " .. level.armor .. " armor")
            local total = 0
            for _, n in ipairs(level:counts()) do total = total + n end
            assert(total == want.men, key .. ": the Level Map counts " .. total)
            level:overview()
        end
        Driver.openLevel("ThangLong")
        assert(Driver.level("ThangLong").mode == "medium", "tests open on Medium")
        Modes.save("hard")
        Driver.openLevel("ThangLong")
        assert(Driver.level("ThangLong").mode == "medium", "whatever is saved")
    end },
    { "Easy leaves a quarter of each kind out, and the rest stand where they do on Medium", function()
        local at = {}
        for _, man in ipairs(Men.places()) do at[man] = true end
        local kinds = {}
        for _, man in ipairs(Men.places(Men.EASY)) do
            assert(at[man], "a man stands somewhere else")
            local kind = man.ambush and "ambush" or man.kind
            kinds[kind] = (kinds[kind] or 0) + 1
        end
        assert(kinds.spear == 16 and kinds.ambush == 8 and kinds.gun == 10 and kinds.pot == 5 and kinds.horse == 5
            and kinds.captain == 1, string.format("%s %s %s %s %s", kinds.spear, kinds.ambush, kinds.gun, kinds.pot, kinds.horse))
        Driver.openLevel("ThangLong", true, "easy")
        local level = Driver.level("ThangLong")
        local bushes = 0
        for _, man in ipairs(level.enemies) do
            if man.hiding then bushes = bushes + 1 end
            if man.kind == "captain" then assert(man.armor == 3, "the captain's plates") end
        end
        assert(bushes == 8 and #level.hides == 8, bushes .. " in " .. #level.hides .. " bushes")
    end },
    { "Retry and Restart level keep the mode, without asking", function()
        local level = ask()
        Driver.tap("up")
        hold("j")
        level.enemies = {}
        level:startAt(14.5, 4.6)
        level.enemies = {}
        Driver.wait(0.3)
        level.armor, level.returns, level.hearts, level.safeFor = 0, 0, 1, 0
        level:hurt("Test")
        assert(level.isLost)
        Driver.wait(2)
        Driver.confirm()
        Driver.waitUntil("a new try", 5, function() return not level.isLost end)
        assert(not level.choosing and level.mode == "easy", "asked again")
        assert(level.hearts == 5 and level.armor == 3 and level.returns == 2, "not full again")
        assert(level.reached == "road" and level:left() < 45, "not from the stone road")
        Driver.tap("p")
        Driver.wait(0.6)
        Driver.tap("down")
        Driver.tap("f")
        Driver.wait(2)
        assert(not level.choosing and level.mode == "easy" and level:left() == 45, "Restart level")
    end },
    { "leaving and coming back asks again and starts at the breach", function()
        local level = ask()
        hold("j")
        level.enemies = {}
        level:startAt(14.5, 4.6)
        Driver.wait(0.3)
        assert(level.reached == "road")
        require("Game.GameManager"):loadLevel(LevelEnum.StartMenu)
        Driver.waitForLevel("StartMenu")
        Modes.force = nil
        require("Game.GameManager"):loadLevel(LevelEnum.ThangLong)
        Driver.waitForLevel("ThangLong")
        assert(level.choosing and not level.reached and level:left() == 60, "not from the breach")
    end },
    { "a practice start takes the chosen mode without asking", function()
        local parts = require("Tests.Parts")
        Modes.save("hard")
        for _, part in ipairs(parts) do
            if part.name == "thanglong-fort" then Driver.openPart(part, true) end
        end
        local level = Driver.level("ThangLong")
        assert(not level.choosing and level.mode == "hard" and level.hearts == 3, "not on Hard")
        for _, part in ipairs(parts) do
            if part.name == "thanglong" then Driver.openPart(part, true) end
        end
        assert(level.choosing, "love . play thanglong does not ask")
    end },
    { "Easy can be finished: every man can be caught, and the fort opens when the last is dead", function()
        local reachable = require("Tests.Reach").reachable
        Driver.openLevel("ThangLong", true, "easy")
        local level = Driver.level("ThangLong")
        for _, man in ipairs(Men.places(Men.EASY)) do
            assert(man.kind == "captain" or reachable(level, man.x, man.y), "no ring catches " .. man.x .. ", " .. man.y)
        end
        level.safeFor = 1e6
        level:startAt(27.6, 4.1)
        Driver.wait(0.5)
        assert(level.shut, "the gate did not shut")
        while #level.enemies > 0 do
            assert(not level.open, "open with " .. #level.enemies .. " left")
            table.remove(level.enemies)
            Driver.step()
        end
        Driver.wait(1)
        assert(level.open, "the east gate stayed shut")
    end },
    { "the sign names the stage he is in", function()
        Driver.openLevel("ThangLong")
        local level = Driver.level("ThangLong")
        assert(level:stage() == "1. The breach", level:stage())
        for _, stop in ipairs({ { 8.5, "2. The kegs" }, { 12.6, "3. The pots" }, { 15.5, "4. The stone road" },
            { 19, "5. The crossed stakes" }, { 28.5, "6. The fort" } }) do
            local x, want = stop[1], stop[2]
            level.safeFor = 1000
            level:startAt(x, 4.1)
            level.enemies = {}
            Driver.wait(0.2)
            assert(level:stage() == want, want .. ": " .. level:stage())
        end
    end },
    { "the stage's name is in the middle of its sign, in both fonts", function()
        local FontLoader = require("Game.Fonts.FontLoader")
        local before = FontLoader.choice
        local ok, problem = pcall(function()
            love.window.setMode(720, 720, { vsync = 0 })
            love.resize(720, 720)
            for _, choice in ipairs({ "Itim", "Geo" }) do
                FontLoader.choice = choice == "Geo" and choice or nil
                Driver.openLevel("ThangLong")
                Driver.wait(4)
                local shot
                love.graphics.captureScreenshot(function(image) shot = image end)
                Driver.draw()
                -- The sign runs from 2 to 18 down the screen, 3 pixels to each. Ink in the T and h of "The":
                local dpi = shot:getHeight() / 720
                local top, bottom
                for y = 7 * dpi, 53 * dpi do
                    for x = 30 * dpi, 75 * dpi do
                        local red, green, blue = shot:getPixel(math.floor(x), math.floor(y))
                        if red + green + blue < 0.6 then top, bottom = top or y, y + 1 end
                    end
                end
                assert(top, choice .. ": no name")
                local above, below = top / dpi - 6, 54 - bottom / dpi
                assert(math.abs(above - below) <= 3, choice .. ": " .. above .. " above, " .. below .. " below")
            end
        end)
        FontLoader.choice = before
        love.window.setMode(BASE_W, BASE_H, { vsync = 0 })
        love.resize(BASE_W, BASE_H)
        assert(ok, problem)
    end },
    { "the other levels have their hearts as before: no armor and no question", function()
        for _, name in ipairs({ "ThiNai", "CourierRide", "ElephantCharge", "OctopusArm" }) do
            Driver.openLevel(name, true, "ask")
            local level = Driver.level(name)
            assert(not level.choosing and level.armor == nil and level.mode == nil, name)
            local hearts = level.hearts
            level.safeFor = 0
            level:hurt("Test")
            assert(level.hearts == hearts - 1, name .. " did not lose a heart")
        end
    end },
}
