-- God mode keeps every heart in the levels that have hearts, and is off again after every test
local Driver = require("Tests.Driver")
local GodMode = require("Game.Debug.GodMode")

local LEVELS = { "ThangLong", "ThiNai", "CourierRide", "ElephantCharge", "OctopusArm" }

-- Take a heart by a hit, as the level would, after its moment of safety has run out
local function hit(level)
    level.safeFor = 0
    return level:hurt("Test")
end

-- Run `body`, then switch god mode off whatever happened
local function withGodMode(body)
    local ok, err = pcall(body)
    GodMode.on = false
    if not ok then error(err, 0) end
end

return {
    { "god mode is off when the game starts", function()
        assert(GodMode.on == false, "god mode is on")
    end },
    { "in every level with hearts, god mode keeps them, and switched off they go again", function()
        withGodMode(function()
            for _, name in ipairs(LEVELS) do
                Driver.openLevel(name)
                local level = Driver.level(name)
                assert(level.hearts and level.hearts >= 3, name .. " has no hearts")
                local start = Driver.life(level)
                assert(hit(level) == true and Driver.life(level) == start - 1, name .. " did not lose a heart with god mode off")
                GodMode.on = true
                for _ = 1, 10 do
                    assert(hit(level) == true, name .. " did not hit under god mode")
                    assert(Driver.life(level) == start - 1, name .. " lost a heart under god mode")
                end
                assert(not level.isLost and not level.isWon, name .. " ended under god mode")
                GodMode.on = false
                assert(hit(level) == true and Driver.life(level) == start - 2, name .. " did not lose a heart once switched off")
            end
        end)
    end },
    { "god mode can be switched on in the middle of a level", function()
        withGodMode(function()
            Driver.openLevel("ThangLong")
            local level = Driver.level("ThangLong")
            local start = Driver.life(level)
            GodMode.on = true
            hit(level)
            assert(Driver.life(level) == start, "lost a heart after switching on")
            GodMode.on = false
            hit(level)
            assert(Driver.life(level) == start - 1, "did not lose a heart after switching off")
        end)
    end },
}
