local Driver = require("Tests.Driver")

local UP, RIGHT, DOWN, LEFT = 0, math.pi / 2, math.pi, 3 * math.pi / 2

local function open()
    Driver.openLevel("PhucAnhEscape")
    return Driver.level("PhucAnhEscape")
end

-- Can the boat be reached by planting one foot after the other, with some pose of the legs each time?
-- A drifting log counts wherever it drifts to.
local function reachable(level)
    local function onHold(x, y)
        for _, hold in ipairs(level.HOLDS) do
            local by = hold.drift and hold.drift.by or 0
            if x >= hold.x - by and x <= hold.x + hold.w + by and y >= hold.y and y <= hold.y + hold.h then
                return true
            end
        end
    end
    local start = level.HOLDS[1].flag
    local seen, queue, at = {}, { { "L", start.x, start.y } }, 1
    while queue[at] do
        local side, x, y = unpack(queue[at])
        at = at + 1
        if x >= level.GOAL_X then return true end
        local other = side == "L" and "R" or "L"
        for i = 0, 71 do
            local angle = i * math.pi / 36
            local ax, ay = level:offset(side, angle)
            local bx, by = level:offset(other, angle)
            local nx, ny = x - ax + bx, y - ay + by
            local key = other .. math.floor(nx / 4) .. ":" .. math.floor(ny / 4)
            if not seen[key] and onHold(nx, ny) and y - ay <= level.WATER then
                seen[key] = true
                table.insert(queue, { other, nx, ny })
            end
        end
    end
    return false
end

-- Turn the crank (K is clockwise) half a turn
local function halfTurn()
    Driver.hold("k")
    Driver.wait(1)
    Driver.release("k")
    Driver.wait(0.4)
end

return {
    { "there is a way over the swamp to the boat", function()
        assert(reachable(open()), "the boat cannot be reached")
    end },
    { "the legs are always opposite, and a planted foot stays put", function()
        local level = open()
        local x, y = level:foot("L")
        Driver.hold("k")
        for _ = 1, 8 do
            Driver.wait(0.1)
            local lx, ly = level:foot("L")
            assert(math.abs(lx - x) < 0.01 and math.abs(ly - y) < 0.01, "the planted foot moved")
            local hx, hy = level:hips()
            local rx, ry = level:foot("R")
            assert(math.abs((lx + rx) / 2 - hx) < 0.01 and math.abs((ly + ry) / 2 - hy - level.FOOT_Y) < 0.01,
                "the legs are not opposite")
        end
        Driver.release("k")
    end },
    { "the knees turn smoothly all the way round, on legs that keep their length", function()
        local level = open()
        local function apart(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
        for _, side in ipairs({ "L", "R" }) do
            local lastX, lastY
            for degree = 0, 360 do
                level.arm = math.rad(degree)
                local kx, ky, hx, hy = level:knee(side)
                local fx, fy = level:foot(side)
                local at = side .. " leg at " .. degree .. " degrees: "
                assert(math.abs(apart(hx, hy, kx, ky) - level.THIGH) < 0.01, at .. "the thigh changed length")
                assert(math.abs(apart(kx, ky, fx, fy) - level.SHIN) < 0.01, at .. "the shin changed length")
                assert((kx - hx) * (side == "L" and -1 or 1) > 0, at .. "the knee bent inwards")
                local jump = lastX and apart(kx, ky, lastX, lastY) or 0
                assert(jump < 1.2, at .. "the knee jumped " .. jump)
                lastX, lastY = kx, ky
            end
        end
    end },
    { "turning clockwise and planting walks forward", function()
        local level = open()
        local start = level:hips()
        Driver.tap("f")
        halfTurn()
        Driver.tap("f")
        halfTurn()
        local x = level:hips()
        assert(x - start > 65 and level.falls == 0, "walked only " .. (x - start))
    end },
    { "planting swaps the foot that holds without moving anything", function()
        local level = open()
        local x, y = level:hips()
        Driver.tap("f")
        Driver.wait(0.5)
        local nx, ny = level:hips()
        assert(level.grip == "R" and math.abs(nx - x) < 0.01 and math.abs(ny - y) < 0.01, "something moved")
    end },
    { "planting on nothing does no harm", function()
        local level = open()
        level:pose("L", 60, 156, DOWN)
        level:pose("R", 98, 156, LEFT)
        level:pose("L", 98, 156, RIGHT - 1.4)
        level.anchor.y = 90
        level:place()
        Driver.tap("f")
        assert(level.grip == "L" and level.falls == 0, "something happened")
    end },
    { "holding the button lets go, and the hips come down on the bank", function()
        local level = open()
        level:pose("L", 60, 130, LEFT)
        level.anchor.y = 100
        level:place()
        Driver.hold("f")
        Driver.wait(1)
        Driver.release("f")
        Driver.wait(0.1)
        local _, y = level:hips()
        assert(not level.grip and math.abs(y - (150 - level.SEAT)) < 0.01, "not lying on the bank: " .. y)
        Driver.tap("f")
        assert(level.grip, "could not plant from the ground")
    end },
    { "the crank keeps looping on flat ground, and the hips come out on top on letting go", function()
        local level = open()
        local start = level.arm
        Driver.hold("j")
        Driver.wait(3) -- a turn and a half
        Driver.release("j")
        assert(start - level.arm > 2.5 * math.pi, "the swing stuck")
        level:pose("L", 40, 156, 0)
        assert(select(2, level:hips()) > 150, "this pose should dip into the bank")
        level:letGo()
        Driver.wait(0.5)
        assert(level.falls == 0 and select(2, level:hips()) == 150 - level.SEAT, "fell through the bank")
    end },
    { "letting go keeps the speed of the swing", function()
        local level = open()
        level:pose("L", 200, 100, LEFT)
        Driver.hold("k")
        Driver.wait(0.3)
        level:letGo()
        local x = level:hips()
        Driver.wait(0.2)
        Driver.release("k")
        assert(math.abs(level:hips() - x) > 5, "dropped straight down")
    end },
    { "falling in the water goes back to the flag", function()
        local level = open()
        level:pose("L", 120, 156, LEFT)
        level:letGo()
        level.body = { x = 120, y = 150 }
        Driver.wait(1)
        assert(level.falls == 1 and level.anchor.x == level.HOLDS[1].flag.x, "not sent back")
    end },
    { "a crocodile sends you back to the last flag", function()
        local level = open()
        level:pose("L", 310, 156, LEFT)
        Driver.tap("f")
        assert(level.checkpoint.x == 308, "the flag was not taken")
        local croc = level:crocs()[1]
        level:letGo()
        level.body = { x = croc.x, y = croc.y }
        level.safeFor = 0
        Driver.wait(0.02)
        assert(level.falls == 1 and level.anchor.x == 308, "not bitten")
    end },
    { "a crocodile at a foot does no harm", function()
        local level = open()
        local croc = level:crocs()[1]
        level:pose("L", croc.x, croc.y, DOWN)
        Driver.wait(0.02)
        assert(level.falls == 0, "a leg was bitten")
    end },
    { "a drifting log carries whoever stands on it", function()
        local level = open()
        local log = level.holds[6]
        level:pose("L", log.x + 17, 178, DOWN)
        level.safeFor = 10
        Driver.wait(1)
        assert(math.abs(level.anchor.x - (log.x + 17)) < 0.01 and math.abs(log.x - log.home) > 8, "left behind")
    end },
    { "reaching the boat wins", function()
        local level = open()
        level:pose("L", level.GOAL_X - 20, 156, LEFT)
        Driver.tap("f")
        assert(level.isWon, "no win at the boat")
    end },
}
