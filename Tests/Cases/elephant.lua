local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("ElephantCharge")
    local level = Driver.level("ElephantCharge")
    level.nextWave = 1000 -- no waves of their own
    return level
end

local function enemy(kind, lane, x)
    return { kind = kind, lane = lane, x = x, y = ({ 110, 150, 190 })[lane], warn = 0, health = 1, fear = 0 }
end

return {
    { "up and down change lanes, and an enemy in the lane costs a heart", function()
        local level = open()
        Driver.tap("w")
        assert(level.lane == 1, "no lane change")
        level.enemies = { enemy("foot", 1, 90) }
        Driver.waitUntil("the hit", 3, function() return level.hearts == 3 end)
    end },
    { "F slows time, the crank aims and F again strikes", function()
        local level = open()
        level.enemies = { { kind = "foot", lane = 2, x = 180, y = 150, warn = 100, health = 1, fear = 0 } }
        Driver.tap("f")
        assert(level.aiming, "not aiming")
        local before = level.travelled
        Driver.wait(0.5)
        assert(level.travelled - before < 5, "time did not slow")
        level.aim = 0
        level.enemies[1].y = 138
        Driver.tap("f")
        assert(not level.aiming, "still aiming")
        Driver.waitUntil("the fireball to land", 3, function() return #level.enemies == 0 end)
    end },
    { "the scream turns horses round and only slows men on foot", function()
        local level = open()
        level.enemies = { enemy("horse", 1, 150), enemy("foot", 3, 150) }
        level:scream()
        local horse, man = level.enemies[1], level.enemies[2]
        Driver.wait(0.4)
        assert(horse.x > 150, "the horse did not flee")
        assert(man.x < 150, "the man ran away too")
    end },
    { "the whole road can be fought through to the fort", function()
        Driver.openLevel("ElephantCharge")
        local level = Driver.level("ElephantCharge")
        level.travelled = level.LENGTH - 5
        level.nextWave = 1000
        Driver.waitUntil("the fort", 3, function() return level.isWon end)
    end },
    { "standing still through the waves loses", function()
        Driver.openLevel("ElephantCharge")
        local level = Driver.level("ElephantCharge")
        Driver.waitUntil("the elephant to fall", 60, function() return level.isLost end)
    end },
}
