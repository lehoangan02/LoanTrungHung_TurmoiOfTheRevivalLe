local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("ThiNai")
    local level = Driver.level("ThiNai")
    level.shoreReload = 1000
    return level
end

return {
    { "the crank steers and the oars change speed", function()
        local level = open()
        local heading, speed = level.me.heading, level.me.speed
        Driver.hold("k")
        Driver.hold("w")
        Driver.wait(0.5)
        assert(level.me.heading > heading and level.me.speed > speed, "the boat did not answer")
    end },
    { "a broadside hits what lies to the side", function()
        local level = open()
        local me = level.me
        me.speed = 0
        local target = level.fleet[1]
        target.x, target.y, target.heading, target.reload = me.x + 60, me.y, -math.pi / 2, 1000
        Driver.tap("f")
        Driver.wait(1)
        assert(target.health < 6, "no hit")
    end },
    { "sinking the three great ships wins", function()
        local level = open()
        for _, ship in ipairs(level.fleet) do
            if ship.great then
                for _ = 1, 6 do level:hitShip(ship) end
            end
        end
        Driver.wait(0.2)
        assert(level.isWon, "no win")
    end },
    { "shore fire is marked, and staying in the mark hurts", function()
        local level = open()
        level.me.speed = 0
        level.splashes = { { x = level.me.x, y = level.me.y, wait = 0.5 } }
        Driver.wait(1)
        assert(level.hearts == 4, "no damage")
    end },
}
