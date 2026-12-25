local Driver = require("Tests.Driver")

local function aim(degrees)
    Driver.openLevel("TowerBlastFort")
    local level = Driver.level("TowerBlastFort")
    Driver.waitUntil("the tower to roll into place", 10, function()
        return level.controlBooleans.displayTrajectoryVisualization
    end)
    level.trajectoryVisualization.launchAngle = math.rad(degrees)
    Driver.step()
    return level
end

return {
    { "hitting the cannon wins and Next Level goes on to the next level", function()
        local level = aim(-14)
        Driver.tap("f")
        Driver.waitUntil("the win banner", 10, function() return level.winBannerTriggered end)
        Driver.wait(1)
        Driver.confirm()
        Driver.waitForLevel("MusicGroove")
    end },
    { "the zone is green exactly where a shot hits", function()
        local level = aim(-14)
        for _, degrees in ipairs({ 2, 10, 14, 30, 50, 73, 78 }) do
            local promised = level:predict(math.rad(-degrees))
            local shot = aim(-degrees)
            Driver.tap("f")
            Driver.waitUntil("the shot to land", 10, function() return shot.isWon or shot.isLost end)
            assert(shot.isWon == promised, degrees .. " degrees: the zone says " .. tostring(promised))
        end
    end },
    { "more stars make a bigger explosion", function()
        local Progress = require("Game.Progress")
        for stars, size in pairs({ [0] = 1, [2] = 1, [3] = 2, [4] = 2, [5] = 3 }) do
            Progress.stars = stars
            local level = aim(-14)
            assert(level.blastSize == size, stars .. " stars gave size " .. level.blastSize)
        end
        Progress.stars = 0
    end },
    { "missing loses, and Retry starts again", function()
        local level = aim(-80)
        Driver.tap("f")
        Driver.waitUntil("the lost banner", 10, function() return level.isLost end)
        assert(not level.isWon, "a miss also counted as a win")
        Driver.wait(1)
        Driver.confirm()
        Driver.waitUntil("the level to restart", 5, function() return not level.isLost end)
        Driver.waitForLevel("TowerBlastFort")
    end },
    { "a shot that flies past the fort counts as a miss", function()
        local level = aim(-30) -- the aim the level starts with
        Driver.tap("f")
        Driver.waitUntil("the lost banner", 10, function() return level.isLost end)
        assert(not level.isWon, "a miss also counted as a win")
    end },
    { "Retry works while J is still held, without picking anything else", function()
        local level = aim(-80)
        Driver.tap("f")
        Driver.waitUntil("the lost banner", 10, function() return level.isLost end)
        Driver.wait(1)
        Driver.hold("j")
        Driver.waitUntil("the level to restart", 5, function() return not level.isLost end)
        Driver.waitForLevel("TowerBlastFort")
    end },
    { "Main Menu works while J is still held, without pressing START", function()
        local level = aim(-80)
        Driver.tap("f")
        Driver.waitUntil("the lost banner", 10, function() return level.isLost end)
        Driver.wait(1)
        Driver.tap("down")
        Driver.hold("j")
        Driver.waitForLevel("StartMenu")
        Driver.wait(4)
        assert(Driver.levelName() == "StartMenu", "START was pressed by the same hold")
        assert(not Driver.level("StartMenu").isTransitioning, "START was pressed by the same hold")
    end },
    { "the crank changes the aim", function()
        local level = aim(-14)
        local before = level.trajectoryVisualization.launchAngle
        Driver.hold("k")
        Driver.wait(0.3)
        assert(level.trajectoryVisualization.launchAngle ~= before, "the aim did not move")
    end },
}
