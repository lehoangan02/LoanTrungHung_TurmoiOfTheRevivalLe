local Driver = require("Tests.Driver")

-- Can the free foot, somewhere on its circle, land on each next spot all the way to the boat?
local function reachable(level)
    local STEP = 22
    local seen, queue = {}, { { 120, 60 } }
    local at = 1
    while queue[at] do
        local x, y = unpack(queue[at])
        at = at + 1
        if y <= level.GOAL_Y then return true end
        for i = 0, 71 do
            local a = i * math.pi / 36
            local nx, ny = x + math.cos(a) * STEP, y + math.sin(a) * STEP
            local key = math.floor(nx / 4) .. ":" .. math.floor(ny / 4)
            if not seen[key] and nx > 4 and nx < 236 and ny <= 90 and level:isLand(nx, ny) then
                seen[key] = true
                table.insert(queue, { nx, ny })
            end
        end
    end
    return false
end

return {
    { "there is a way over the swamp to the boat", function()
        Driver.openLevel("PhucAnhEscape")
        assert(reachable(Driver.level("PhucAnhEscape")), "the boat cannot be reached")
    end },
    { "stepping on land moves on, stepping in water costs a heart", function()
        Driver.openLevel("PhucAnhEscape")
        local level = Driver.level("PhucAnhEscape")
        Driver.tap("f")
        assert(math.abs(level.planted.y - 38) < 0.01 and level.hearts == 3, "the step north did not happen")
        level.planted = { x = 30, y = -10 }
        level.angle = -math.pi / 2
        Driver.tap("f")
        assert(level.hearts == 2 and level.planted.y == -10, "stepping in the water cost nothing")
    end },
    { "the crank swings the free foot round the planted one", function()
        Driver.openLevel("PhucAnhEscape")
        local level = Driver.level("PhucAnhEscape")
        local before = level.angle
        Driver.hold("k")
        Driver.wait(0.5)
        assert(level.angle > before + 1, "the foot did not swing")
    end },
    { "reaching the boat wins", function()
        Driver.openLevel("PhucAnhEscape")
        local level = Driver.level("PhucAnhEscape")
        level.planted = { x = 120, y = level.GOAL_Y + 10 }
        Driver.tap("f")
        assert(level.isWon, "no win at the boat")
    end },
}
