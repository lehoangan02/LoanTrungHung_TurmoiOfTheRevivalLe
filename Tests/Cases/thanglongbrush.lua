-- The ring bends round what it would only brush, moves off a wall until it can close, and crosses where it will stop
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Jump = require("Game.Levels.ThangLong.Jump")
local Ring = require("Game.Levels.ThangLong.Ring")

local R, TURN = 38, 2 * math.pi

local function open(ux, uy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1e6
    if ux then level:startAt(ux, uy) end
    level.enemies, level.shots = { { x = 2000, y = 336 } }, {}
    local strike = level.strike
    level.strike = function() end -- so no crate breaks on the way round
    return level, strike
end

local function gallop(level, way, turn, every)
    local ridden, spent = 0, 0
    level.riding, level.way, level.lap = true, way, way * 0.02
    while ridden < turn - 1e-6 do
        local from = level.aim
        local jumps = level.jumps
        level:ride(way * math.min(0.05, turn - ridden))
        spent = spent + jumps - level.jumps
        if level.leap then
            while level.leap do level:fly(1 / 60) end
        elseif every then
            every()
        end
        local moved = ((level.aim - from) * way) % TURN
        if moved > TURN - 0.01 then moved = 0 end
        if moved < 1e-6 then break end
        ridden = ridden + moved
    end
    return ridden, spent
end

-- The horse at `off` from the middle (cx, cy) of the ring he wants
local function stand(level, cx, cy, dx, dy)
    level.x, level.y, level.aim = cx + dx, cy + dy, math.atan2(-dy, -dx)
    level.geo, level.leap, level.jumps, level.riding, level.lap = nil, nil, 2, false, 0
    level:follow(1)
end

local function closesClean(level, name)
    assert(#level:marks() == 0, name .. ": " .. #level:marks() .. " marked")
    for way = -1, 1, 2 do
        local x, y = level.x, level.y
        local ridden, spent = gallop(level, way, TURN)
        assert(ridden > TURN - 0.01 and spent == 0, name .. ": rode " .. ridden .. " with " .. spent .. " jumps")
        assert(math.abs(level.x - x) + math.abs(level.y - y) < 1, name .. ": did not close")
        stand(level, select(1, level:center()), select(2, level:center()), x - select(1, level:center()),
            y - select(2, level:center()))
    end
end

local cases = {}
local function case(name, run) table.insert(cases, { name, run }) end

-- The places were worked out from An's pictures (notes 5 to 7 of 30 December 2026)
case("by the fort's wall the ring closes with nothing marked", function()
    local level = open(27.6, 4)
    level:shutFort(1)
    local face = Map.at(Map.fort.left + Map.fort.wall, 0)
    local _, cy = Map.at(0, 2.2)
    stand(level, face + 25, cy, 18, -32)
    closesClean(level, "note 5")
end)

case("a brush with the bamboo at a fence's end bends the ring, with nothing marked", function()
    local level = open(5, 4.1)
    local fence = Map.at(6.25, 0)
    stand(level, fence + 51, 170, 17, -37)
    closesClean(level, "note 6")
end)

case("a brush with the closing stakes bends the ring, with nothing marked", function()
    local level = open(18.2, 4.1)
    assert(level.barred[5])
    local fence = Map.at(17, 0)
    local _, south = Map.at(0, 3.35)
    stand(level, fence + 51, south + 12, -34, -9)
    closesClean(level, "note 7")
end)

case("a brushed crate is left standing outside the bent ring", function()
    local level, strike = open()
    local cx, cy = Map.at(3, 4.6)
    local crate = { kind = "crate", x = cx + R - 8 + Map.LONG, y = cy - 8, w = 16, h = 16 }
    table.insert(level.breakables, crate)
    level.changes = level.changes + 1
    stand(level, cx, cy, -R, 0)
    assert(#level:marks() == 0, "marked")
    local path = select(3, level:ringNow())
    assert(Ring.at(path, math.pi) < R - 6, "not bent: " .. Ring.at(path, math.pi))
    strike(level)
    local there = false
    for _, thing in ipairs(level.breakables) do there = there or thing == crate end
    assert(there, "broke a crate outside the ring")
    crate.x = cx + R - 18 + Map.LONG -- now further in than a brush
    level.changes = level.changes + 1
    stand(level, cx, cy, -R, 0)
    assert(#level:marks() == 1 and level:marks()[1].cost == 2, "not jumped")
end)

case("swinging the ring by walls, stakes and crates never moves the horse or leaves him off the ring", function()
    local level = open(27.6, 4)
    level:shutFort(1)
    local f = Map.fort
    local x1, y1 = Map.at(f.left + f.wall, f.top - f.wall)
    local x2, y2 = Map.at(f.right - f.wall, f.bottom + f.wall)
    local checked, open_, corners = 0, 0, 0
    for _, x in ipairs({ x1 + 4, x1 + 14, x1 + 40, x2 - 4, x2 - 20, x1 + 150 }) do
        for _, y in ipairs({ y1 + 4, y1 + 16, y1 + 90, y2 - 4, y2 - 30 }) do
            if Map.canRide(x, y, level.breakables) then
                level.x, level.y, level.aim, level.geo, level.wanted = x, y, 0, nil, nil
                -- Deep in a corner there is no ring that closes to be had. He cannot ride there: the ring rounds it.
                local any = false
                for k = 0, 63 do
                    any = any or level:closes(level:fit(k * TURN / 64))
                end
                if not any then
                    corners = corners + 1
                    local deep = math.min(x - x1, x2 - x) < 20 and math.min(y - y1, y2 - y) < 20
                    assert(deep, string.format("no ring closes at %.0f, %.0f, which is no corner", x, y))
                end
                for _ = 1, 40 do
                    level:swing(TURN / 40)
                    local path = select(3, level:ringNow())
                    local cx, cy = level:center()
                    local px, py = Ring.point(cx, cy, path, level.aim)
                    assert(level.x == x and level.y == y, "swinging moved him")
                    assert((px - x) ^ 2 + (py - y) ^ 2 < 0.6 ^ 2, string.format("ring off him at %.0f, %.0f", x, y))
                    checked = checked + 1
                    if not any or level:closes(cx, cy) then open_ = open_ + 1 end
                end
            end
        end
    end
    io.stdout:write(string.format("      %d of %d rings can close, %d corner places\n", open_, checked, corners))
    assert(checked > 800 and open_ == checked, open_ .. " of " .. checked)
end)

case("over the whole map the marks, the cross and the ride agree, high jumps and all", function()
    local tried, yellow, orange, stopped = 0, 0, 0, 0
    for _, start in ipairs({ 3, 19, 27.6 }) do
        local level = open(start, 4.1)
        if start > 27 then level:shutFort(1) end
        love.math.setRandomSeed(start * 10)
        for _ = 1, 2500 do
            local x, y = Map.at(love.math.random() * (start > 27 and 9 or 26) + (start > 27 and 26.5 or 0),
                love.math.random() * 7 + 0.7)
            local aim, way = love.math.random() * TURN, love.math.random() < 0.5 and 1 or -1
            -- Clear by a hair: a ring grazing an edge from exactly on it is finer than the marks' samples
            local clear = Map.canRide(x, y, level.breakables)
            for _, d in ipairs({ { 0.1, 0 }, { -0.1, 0 }, { 0, 0.1 }, { 0, -0.1 } }) do
                clear = clear and Map.canRide(x + d[1], y + d[2], level.breakables)
            end
            if clear and Map.dry(x + math.cos(aim) * R, y + math.sin(aim) * R) then
                tried = tried + 1
                level.x, level.y, level.aim, level.way, level.geo, level.leap = x, y, aim, way, nil, nil
                level.riding, level.lap, level.jumps = true, way * 0.02, love.math.random(0, 2)
                level:center()
                aim = level.aim
                local marks, shown = level:marks(), level:ringMarks()
                local stop = shown.stops[1]
                local cx, cy, path = level:ringNow()
                local ridden, spent = gallop(level, way, TURN - 0.05)
                local place = string.format("at %.0f, %.0f aim %.2f way %d", x, y, aim, way)
                local cost, block = 0, nil
                for _, mark in ipairs(marks) do
                    if not mark.jump then block = mark break end
                    cost = cost + mark.cost
                    if mark.cost == 2 then orange = orange + 1 else yellow = yellow + 1 end
                end
                assert(spent == cost, place .. ": marked " .. cost .. " jumps, spent " .. spent)
                if block then
                    local off = ((stop - aim) * way) % TURN
                    if off < TURN - 0.1 then
                        stopped = stopped + 1
                        local sx, sy = Ring.point(cx, cy, path, stop)
                        assert(math.abs(ridden - off) < 0.05 and math.abs(level.x - sx) + math.abs(level.y - sy) < 3,
                            place .. ": cross at " .. off .. ", rode " .. ridden)
                    end
                else
                    assert(not stop and ridden > TURN - 0.1, place .. ": stopped with no cross, " .. ridden)
                end
            end
        end
    end
    io.stdout:write(string.format("      %d rings: %d yellow, %d orange, %d stops\n", tried, yellow, orange, stopped))
    assert(tried > 1500 and yellow > 100 and orange > 100 and stopped > 100)
end)

case("high jumps over the barricades never take him out of the shut fort", function()
    local level = open(27.6, 4)
    level:shutFort(1)
    love.math.setRandomSeed(5)
    local west, right = Map.doors.west, Map.at(Map.fort.right, 0)
    local _, top = Map.at(0, Map.fort.top)
    local _, bottom = Map.at(0, Map.fort.bottom)
    local high = 0
    for _, r in ipairs(Map.solids) do
        if r.kind == "barricade" then
            for _ = 1, 300 do
                local x = r.x + love.math.random(-20, r.w + 20)
                local y = r.y + (love.math.random() < 0.5 and -1 or 1) * love.math.random(5, 40)
                if Map.canRide(x, y, level.breakables) then
                    level.x, level.y, level.aim, level.geo, level.leap = x, y, love.math.random() * TURN, nil, nil
                    level.jumps = 2
                    local _, spent = gallop(level, love.math.random() < 0.5 and 1 or -1, 1 + love.math.random() * 5,
                        function() assert(Map.canRide(level.x, level.y, level.breakables), "inside something") end)
                    if spent == 2 then high = high + 1 end
                    assert(level.x > west.x and level.x < right and level.y > top and level.y < bottom,
                        string.format("out of the fort at %.0f, %.0f", level.x, level.y))
                end
            end
        end
    end
    assert(high > 30, high .. " high jumps")
end)

return cases
