local Driver = require("Tests.Driver")

local function crankTo(value)
    Driver.holdUntil("j", "the crank to reach " .. value, 40, function()
        return Driver.level("SoldierLoadCannon").soldier.crankValue <= value
    end)
end

return {
    { "dodging both shots and loading the cannon leads to the fort", function()
        Driver.openLevel("SoldierLoadCannon")
        local level = Driver.level("SoldierLoadCannon")
        -- Wait out the bullet warning before crossing the window
        crankTo(-5)
        Driver.waitUntil("the bullet", 10, function() return level.soldier.bulletAnimFired end)
        -- Wait for the cannonball to land in the straw before walking under it
        crankTo(-13)
        Driver.waitUntil("the ball to land in the straw", 15, function() return level.isCannonBallInStraw() end)
        Driver.hold("j")
        Driver.waitForLevel("TowerBlastFort", 40)
    end },
    { "standing in front of the window loses, and Retry starts again", function()
        Driver.openLevel("SoldierLoadCannon")
        local level = Driver.level("SoldierLoadCannon")
        crankTo(-6.3)
        Driver.waitUntil("the lost banner", 15, function() return level.isLost end)
        Driver.wait(1)
        Driver.confirm()
        Driver.waitUntil("the level to restart", 5, function() return not level.isLost end)
        Driver.waitForLevel("SoldierLoadCannon")
        assert(level.soldier.crankValue == 0, "the soldier did not go back to the start")
    end },
}
