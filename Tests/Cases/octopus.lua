local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("OctopusArm")
    local level = Driver.level("OctopusArm")
    level.spawnIn = 1000
    return level
end

return {
    { "the crank swings the arm and up stretches it", function()
        local level = open()
        local tip = level.joints[#level.joints]
        Driver.wait(1)
        local x, y = tip.x, tip.y
        Driver.hold("k")
        Driver.wait(0.3)
        Driver.release("k")
        Driver.hold("w")
        Driver.wait(0.5)
        assert(tip.x > x + 20 and level.reach > 130, "the arm did not move: " .. tip.x - x)
    end },
    { "shooting a flyer knocks it down, and fifteen win", function()
        local level = open()
        Driver.wait(1.5)
        level.downed = 14
        local tip = level.joints[#level.joints]
        level.flyers = { { x = tip.x, y = tip.y - 40, vx = 0, kind = "kite", bombIn = 100 } }
        level.puffs = {}
        Driver.tap("f")
        Driver.waitUntil("the hit", 3, function() return level.isWon end)
    end },
    { "bombs on the arm cost hearts", function()
        local level = open()
        for _ = 1, 3 do
            local joint = level.joints[7]
            level.bombs = { { x = joint.x, y = joint.y, vy = 0 } }
            Driver.wait(1.7)
        end
        assert(level.isLost, "the arm survived")
    end },
}
