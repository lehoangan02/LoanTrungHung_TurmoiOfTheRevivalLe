local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.enemies, level.spawnIn = {}, 1000
    return level
end

return {
    { "a full lap catches the soldiers inside the ring, and only those", function()
        local level = open()
        local inside = { x = level.center.x, y = level.center.y, vx = 0, vy = 0 }
        local outside = { x = 20, y = 60, vx = 0, vy = 0 }
        level.enemies = { inside, outside }
        Driver.holdUntil("k", "a lap", 5, function() return level.caught == 1 end)
        assert(#level.enemies == 1 and level.enemies[1] == outside, "caught the wrong one")
    end },
    { "F swings the ring to the other side of the horse", function()
        local level = open()
        local x, y = level:horse()
        local centerY = level.center.y
        Driver.tap("f")
        local x2, y2 = level:horse()
        assert(math.abs(x - x2) < 0.01 and math.abs(y - y2) < 0.01, "the horse jumped")
        assert(level.center.y > centerY, "the ring did not move")
    end },
    { "ten caught wins and leads on", function()
        local level = open()
        level.caught = 9
        level.enemies = { { x = level.center.x, y = level.center.y, vx = 0, vy = 0 } }
        Driver.holdUntil("k", "the last lap", 5, function() return level.isWon end)
        Driver.wait(2.5)
        Driver.confirm()
        Driver.waitForLevel("PhucAnhEscape")
    end },
    { "three spear wounds lose, and Retry starts again", function()
        local level = open()
        for _ = 1, 3 do
            local x, y = level:horse()
            level.enemies = { { x = x, y = y, vx = 0, vy = 0 } }
            Driver.wait(1.6)
        end
        assert(level.isLost, "still alive with " .. level.hearts)
        level.enemies = {}
        Driver.wait(2)
        Driver.confirm()
        Driver.waitUntil("a fresh start", 5, function() return level.hearts == 3 end)
    end },
}
