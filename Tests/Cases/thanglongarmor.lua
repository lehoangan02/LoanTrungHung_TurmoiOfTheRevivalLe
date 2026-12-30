-- Armor takes a hit before hearts, a plate at a time, and comes back after a while without a hit
local Driver = require("Tests.Driver")
local GodMode = require("Game.Debug.GodMode")
local Sfx = require("Game.Audio.Sfx")

-- Alone on the field
local function open(mode)
    Driver.openLevel("ThangLong", false, mode)
    local level = Driver.level("ThangLong")
    level.enemies, level.shots, level.pots = {}, {}, {}
    return level
end

local function hit(level)
    level.safeFor = 0
    assert(level:hurt("Test"))
end

local function has(level, hearts, armor, when)
    assert(level.hearts == hearts and level.armor == armor,
        string.format("%s: %d hearts and %d plates, not %d and %d", when, level.hearts, level.armor, hearts, armor))
end

return {
    { "a plate goes before a heart, with the same moment of safety, a clang and sparks", function()
        local level = open("medium")
        local real, played = Sfx.play, {}
        Sfx.play = function(name) table.insert(played, name) end
        local ok, err = pcall(function()
            assert(level:hurt("Test"))
            has(level, 5, 0, "the first hit")
            assert(level.safeFor == 1.5 and level.shakeAmount == 3 and level.sparked, "not a hit like any other")
            assert(not level:hurt("Test"), "no moment of safety")
            hit(level)
            has(level, 4, 0, "the second")
            assert(not level.sparked, "sparks off a heart")
            assert(table.concat(played, " ") == "clang thud", table.concat(played, " "))
        end)
        Sfx.play = real
        assert(ok, err)
    end },
    { "a plate comes back after 8 s without a hit, and a hit starts the 8 s again", function()
        local level = open("medium")
        hit(level)
        Driver.wait(7.9)
        has(level, 5, 0, "at 7.9 s")
        Driver.wait(0.15)
        has(level, 5, 1, "at 8 s")
        hit(level)
        Driver.wait(6)
        hit(level) -- a heart, with no plate left
        Driver.wait(7.9)
        has(level, 4, 0, "7.9 s after the last hit")
        Driver.wait(0.15)
        has(level, 4, 1, "8 s after it")
        for _ = 1, 3 do
            hit(level)
            Driver.wait(8.1)
        end
        has(level, 4, 1, "on Medium it always comes back")
    end },
    { "on Easy one comes back at 8 s, the next 4 s later, and no more than two in a ride", function()
        local level = open("easy")
        for _ = 1, 3 do hit(level) end
        has(level, 5, 0, "three hits")
        Driver.wait(8.1)
        has(level, 5, 1, "8 s")
        Driver.wait(3.8)
        has(level, 5, 1, "11.9 s")
        Driver.wait(0.2)
        has(level, 5, 2, "12 s")
        Driver.wait(9)
        has(level, 5, 2, "both returns used")
        assert(level.returns == 0)
        hit(level)
        hit(level)
        Driver.wait(13)
        has(level, 5, 0, "none comes back now")
        hit(level)
        has(level, 4, 0, "hearts after that")
    end },
    { "Hard has no armor", function()
        local level = open("hard")
        has(level, 3, 0, "at the start")
        hit(level)
        Driver.wait(9)
        has(level, 2, 0, "after a hit")
    end },
    { "god mode keeps plates and hearts", function()
        local level = open("easy")
        GodMode.on = true
        local ok, err = pcall(function()
            for _ = 1, 6 do hit(level) end
            has(level, 5, 3, "under god mode")
        end)
        GodMode.on = false
        assert(ok, err)
    end },
    { "clouds slow him but never cost a heart or a plate", function()
        for _, mode in ipairs({ "easy", "medium", "hard" }) do
            local level = open(mode)
            local hearts, armor = level.hearts, level.armor
            level.safeFor = 0
            table.insert(level.clouds, { x = level.x, y = level.y, age = 0 })
            table.insert(level.pots, { x1 = level.x + 60, y1 = level.y, x2 = level.x, y2 = level.y, age = 0 })
            Driver.wait(1.5)
            assert(level:slowed(), "not slowed")
            Driver.hold("f")
            Driver.hold("k")
            Driver.wait(2)
            Driver.release("k")
            Driver.release("f")
            has(level, hearts, armor, mode)
        end
    end },
}
