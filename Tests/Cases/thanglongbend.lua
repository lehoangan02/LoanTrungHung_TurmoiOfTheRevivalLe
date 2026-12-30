-- At water, walls and a fence barred behind him the ring bends instead of stopping the horse, and what is soft he jumps
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Ring = require("Game.Levels.ThangLong.Ring")

local R, TURN = 38, 2 * math.pi

local function open(ux, uy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 100000
    if ux then level:startAt(ux, uy) end
    level.enemies, level.shots = { { x = 2000, y = 336 } }, {} -- someone far off, so the level is not already won
    return level
end

-- Run `body` with the level's strike doing nothing, so crates and kegs stay as they are
local function quietly(level, body)
    local strike = level.strike
    level.strike = function() end
    local ok, problem = pcall(body)
    level.strike = strike
    assert(ok, problem)
end

-- Ride `turn` radians in small steps, jumps and all. `every` sees each place he stands on the ground.
local function gallop(level, way, turn, every)
    local ridden, jumps = 0, 0
    level.riding, level.way, level.lap = true, way, way * 0.02
    while ridden < turn - 1e-6 do
        local from = level.aim
        level:ride(way * math.min(0.05, turn - ridden))
        if level.leap then
            jumps = jumps + 1
            while level.leap do level:fly(1 / 60) end
        elseif every then
            every()
        end
        local moved = ((level.aim - from) * way) % TURN
        if moved > TURN - 0.01 then moved = 0 end
        if moved < 1e-6 then break end
        ridden = ridden + moved
    end
    return ridden, jumps
end

-- Stand the horse on the ring round (cx, cy) at angle `aim`, the ring as it is there
local function on(level, cx, cy, aim)
    local path = level:pathAt(cx, cy)
    level.x, level.y = Ring.point(cx, cy, path, aim)
    level.aim, level.jumps, level.leap = aim, 2, nil
    level.geo = { cx = cx, cy = cy, rho = Ring.at(path, aim), path = path, x = level.x, y = level.y, aim = aim,
        changes = level.changes, list = level.breakables }
    level:follow(1)
end

local function legal(level)
    assert(Map.canRide(level.x, level.y, level.breakables), string.format("off legal ground at %.1f, %.1f", level.x, level.y))
end

-- The sharpest turn the path takes between steps of 0.05 rad, where a circle turns 0.05
local function sharpest(path, cx, cy)
    local worst, last = 0, nil
    for i = 0, 140 do
        local a = i * TURN / 126
        local x, y = Ring.point(cx, cy, path, a)
        local nx, ny = Ring.point(cx, cy, path, a + TURN / 126)
        local heading = math.atan2(ny - y, nx - x)
        if last then worst = math.max(worst, math.abs((heading - last + math.pi) % TURN - math.pi)) end
        last = heading
    end
    return worst
end

local cases = {}
local function case(name, run) table.insert(cases, { name, run }) end

for number, south in ipairs({ 55, 21 }) do
    case("reported case " .. number .. ": a long stretch over the second fence is jumped, both ways", function()
        local level = open(5, 4.1)
        local fence = Map.at(6.25, 0)
        local cx = fence - 30 -- the ring reaches just past the fence, and comes back without landing there
        local cy = Map.banks(cx) + south
        quietly(level, function()
            for _, way in ipairs({ -1, 1 }) do
                on(level, cx, cy, 0)
                level.riding, level.way, level.lap = false, way, 0
                local marks = level:marks()
                assert(#marks > 0, "nothing marked")
                for _, mark in ipairs(marks) do assert(mark.jump, "red") end
                local ridden, jumps = gallop(level, way, TURN, function() legal(level) end)
                assert(ridden > TURN - 0.01 and jumps == 1, ridden .. " ridden, " .. jumps .. " jumps")
                assert(level.x < fence, "left beyond the fence")
            end
        end)
    end)
end

-- Where a ring must bend: its middle 12 px inside the line it must not cross, on each side of the map
local function bends(level)
    local top, bottom = Map.banks(Map.at(19.8, 0))
    local wall = Map.at(Map.fort.left + Map.fort.wall, 0)
    return {
        { "north bank", Map.at(19.8, 0), top - 12 },
        { "south bank", Map.at(19.8, 0), bottom + 12 },
        { "west end", Map.gate + 24, select(2, Map.at(0, 4.1)) },
        { "fort wall", wall + 34, select(2, Map.at(0, 2.2)) },
    }
end

case("a bent ring is one smooth loop on legal ground, ridden all the way round", function()
    local level = open(27.6, 4)
    level:shutFort(1)
    quietly(level, function()
        for _, at in ipairs(bends(level)) do
            local name, cx, cy = at[1], at[2], at[3]
            local path = level:pathAt(cx, cy)
            assert(path, name .. ": no bend")
            local bend = sharpest(path, cx, cy)
            assert(bend < 0.35, name .. ": a corner of " .. bend)
            for _, way in ipairs({ -1, 1 }) do
                -- from the angle where it is nearest the full circle
                local start = 0
                for a = 0, TURN, 0.1 do if Ring.at(path, a) > Ring.at(path, start) then start = a end end
                on(level, cx, cy, start)
                local x, y, px, py = level.x, level.y, level.x, level.y
                local ridden = gallop(level, way, TURN, function()
                    legal(level)
                    assert((level.x - px) ^ 2 + (level.y - py) ^ 2 < 4 ^ 2, name .. ": the horse snapped")
                    px, py = level.x, level.y
                end)
                assert(ridden > TURN - 0.01, name .. ": stopped after " .. ridden)
                assert(math.abs(level.x - x) + math.abs(level.y - y) < 1, name .. ": did not close")
            end
        end
    end)
end)

case("the bend is what catches: men and kegs between it and the full circle are spared", function()
    local level = open(19, 4.1)
    local cx = Map.at(19.8, 0)
    local cy = Map.banks(cx) - 12
    local path = level:pathAt(cx, cy)
    on(level, cx, cy, math.pi / 2)
    level.geo.path = path
    local north = math.pi / 2 -- angles name the horse's side: at pi / 2 he is above the middle
    local r = Ring.at(path, north)
    assert(r < R - 8, "not bent enough: " .. r)
    local function man(y) return { x = cx, y = y, hp = 1, section = 3, kind = "spear" } end
    local outside, inside = man(cy - (r + R) / 2), man(cy + 20)
    level.enemies = { outside, inside, { x = 3000, y = 336, hp = 1 } }
    local spared = { kind = "kegs", x = cx - 4, y = cy - (r + R) / 2 - 4, w = 8, h = 8 }
    local lit = { kind = "kegs", x = cx - 4, y = cy + 16, w = 8, h = 8 }
    table.insert(level.breakables, spared)
    table.insert(level.breakables, lit)
    local seen = {}
    local light, kill = level.light, level.kill
    level.light = function(_, list) for _, thing in ipairs(list) do seen[thing] = true end end
    level.kill = function(self, x, y, radius, set, bent)
        local victims, saved = kill(self, x, y, radius, set, bent)
        for _, victim in ipairs(victims) do seen[victim] = true end
        return victims, saved
    end
    local ok, problem = pcall(level.strike, level)
    level.light, level.kill = light, kill
    assert(ok, problem)
    local alive = {}
    for _, enemy in ipairs(level.enemies) do alive[enemy] = true end
    assert(alive[outside], "the man beyond the bend was caught")
    assert(not alive[inside], "the man inside was not caught")
    assert(seen[lit] and not seen[spared], "kegs: " .. tostring(seen[lit]) .. " " .. tostring(seen[spared]))
end)

case("letting go anywhere on a bend leaves him where he is, and he can ride on from there", function()
    local level = open(27.6, 4)
    level:shutFort(1)
    quietly(level, function()
        for _, at in ipairs(bends(level)) do
            local name, cx, cy = at[1], at[2], at[3]
            for a = 0, TURN, TURN / 48 do
                on(level, cx, cy, a)
                if Map.canRide(level.x, level.y, level.breakables) then
                    local x, y = level.x, level.y
                    level.riding, level.lap = false, 0
                    local gx, gy = level:center()
                    assert(math.abs(gx - cx) + math.abs(gy - cy) < 0.01, name .. ": the ring moved on letting go")
                    for _, turn in ipairs({ 0.3, -0.6 }) do
                        level:swing(turn)
                        level:center()
                        local path = select(3, level:ringNow())
                        local mx, my = level:center()
                        local px, py = Ring.point(mx, my, path, level.aim)
                        assert((px - x) ^ 2 + (py - y) ^ 2 < 0.6 ^ 2, string.format("%s: the ring left the horse by %.1f",
                            name, math.sqrt((px - x) ^ 2 + (py - y) ^ 2)))
                        assert(level.x == x and level.y == y, name .. ": swinging moved him")
                    end
                    for _, way in ipairs({ -1, 1 }) do
                        local nx, ny = level.x, level.y
                        gallop(level, way, 0.4, function()
                            legal(level)
                            assert((level.x - nx) ^ 2 + (level.y - ny) ^ 2 < 4 ^ 2, name .. ": the horse snapped")
                            nx, ny = level.x, level.y
                        end)
                    end
                end
            end
        end
    end)
end)

case("never stuck: from anywhere he can be, some ring takes him somewhere", function()
    for _, start in ipairs({ 3, 19, 27.6 }) do
        local level = open(start, 4.1)
        if start > 27 then level:shutFort(1) end
        quietly(level, function()
            local places = 0
            for x = Map.gate, Map.width, 23 do
                for y = 10, Map.height - 10, 23 do
                    if Map.canRide(x, y, level.breakables) then
                        places = places + 1
                        local free = false
                        for k = 0, 15 do
                            local aim = k * TURN / 16
                            level.x, level.y = x, y
                            if not level:blocked(aim) then
                                for way = -1, 1, 2 do
                                    level.x, level.y, level.aim, level.jumps, level.leap = x, y, aim, 0, nil
                                    if gallop(level, way, 0.4) > 0.3 then free = true break end
                                end
                            end
                            if free then break end
                        end
                        assert(free, string.format("stuck at %.1f, %.1f start %s", x, y, start))
                    end
                end
            end
            assert(places > 1100, places .. " places")
        end)
    end
end)

-- Ride about at random from (x, y): `check` sees every place
local function wander(level, x, y, rides, check)
    level.x, level.y, level.geo = x, y, nil
    level.aim = 0
    for _ = 1, rides do
        local aim = love.math.random() * TURN
        if not level:blocked(aim) then
            level.aim, level.jumps = aim, 2
            local way, turn = love.math.random() < 0.5 and 1 or -1, 0.3 + love.math.random() * 4
            WAS = string.format("from %.3f, %.3f aim %.4f way %d turn %.3f", level.x, level.y, level.aim, way, turn)
            gallop(level, way, turn, function()
                legal(level)
                check()
            end)
            check()
        end
    end
end

case("a fence barred behind him is never got back over, by jump, bamboo or bend", function()
    for number, ux in pairs({ [2] = 6.25, [3] = 11.35, [5] = 17.0 }) do
        local level = open(ux + 1.2, 4.1)
        assert(level.barred[number])
        local fence = Map.at(ux, 0)
        quietly(level, function()
            for _, uy in ipairs({ 1.5, 2.6, 4.1, 5.6, 6.8 }) do
                local x, y = Map.at(ux + 0.45, uy)
                if Map.canRide(x, y, level.breakables) then
                    wander(level, x, y, 150, function()
                        assert(level.x > fence, string.format("west of fence %d at %.0f, %.0f %s", number, level.x, level.y, WAS))
                        if level.x > fence + 120 then level.x, level.y = x, y level.geo = nil end -- stay by the fence
                    end)
                end
            end
        end)
    end
end)

case("nobody gets round the shut gates of the fort, or out through its walls", function()
    local level = open(27.6, 4)
    level:shutFort(1)
    level.boss = nil
    local west = Map.doors.west
    local left, right = Map.at(Map.fort.left, 0), Map.at(Map.fort.right, 0)
    local _, top = Map.at(0, Map.fort.top)
    local _, bottom = Map.at(0, Map.fort.bottom)
    quietly(level, function()
        for _, from in ipairs({ { 27.6, 4 }, { 28, 1.6 }, { 28, 6.6 }, { 34.6, 2 }, { 34.6, 6 }, { 31, 4 } }) do
            local x, y = Map.at(from[1], from[2])
            if Map.canRide(x, y, level.breakables) then
                wander(level, x, y, 130, function()
                    assert(level.x > west.x and level.x < right and level.y > top and level.y < bottom,
                        string.format("out of the fort at %.0f, %.0f", level.x, level.y))
                end)
            end
        end
        for _, uy in ipairs({ 1.6, 4.1, 6.6 }) do
            local x, y = Map.at(Map.fort.left - 0.6, uy)
            if Map.canRide(x, y, level.breakables) then
                wander(level, x, y, 130, function()
                    -- north and south of its walls is open ground, which is not inside
                    assert(level.x < left + 40 or level.x > right or level.y < top or level.y > bottom,
                        string.format("into the fort at %.0f, %.0f", level.x, level.y))
                    if level.x < left - 120 then level.x, level.y = x, y level.geo = nil end
                end)
            end
        end
    end)
end)

case("aiming beside closed stakes or a fort wall, the ring never flips past them, sticks early or pops", function()
    local west = Map.sections[2].west
    local wall = Map.at(Map.fort.left + Map.fort.wall, 0)
    for _, from in ipairs({ { 7.5, west, "stakes" }, { 27.6, wall, "wall" } }) do
        local level = open(from[1], 4.1)
        if from[3] == "wall" then level:shutFort(1) end
        for _, off in ipairs({ 14, 22, 27, 34, 45, 60 }) do
            for _, uy in ipairs({ 2.6, 4.1 }) do
                for _, way in ipairs({ -1, 1 }) do
                    level.x, level.y = from[2] + off, select(2, Map.at(0, uy))
                    if Map.canRide(level.x, level.y, level.breakables) then
                        level.geo, level.wanted, level.aimed, level.sliding, level.aim = nil, nil, nil, nil, 0
                        local name = string.format("%s +%d, %.1f", from[3], off, uy)
                        local px, py, ppath
                        for _ = 1, 126 do
                            level:swing(way * TURN / 126)
                            level:slide(1 / 60, way * TURN / 126)
                            assert(level:ringNow() > from[2], name .. ": the middle is past it")
                            local cx, cy, path = level:ringDrawn()
                            local gone = px and Ring.apart(px, py, ppath, cx, cy, path) or 0
                            assert(gone < 14, string.format("%s: the drawn ring popped %.0f px", name, gone))
                            px, py, ppath = cx, cy, path
                        end
                        for _ = 1, 15 do level:slide(1 / 60, 0) end
                        assert(not level.sliding, name .. ": still sliding")
                    end
                end
            end
        end
    end
end)

-- A jump puts him exactly where a stretch ends. There, rounding can place him inside the whole of a joined stretch and
-- past its last piece at once, which once stopped the game.
table.insert(cases, { "landing exactly at the end of a joined fence and bamboo is no gap in it", function()
    local Jump = require("Game.Levels.ThangLong.Jump")
    local level = open()
    local joined = 0
    for _, ux in ipairs({ 4.1, 6.25 }) do
        local fence = (Map.at(ux, 0))
        local top = Map.banks(fence)
        for dx = -36, 36, 6 do
            for dy = 0, 60, 4 do
                local cx, cy = fence + dx, top + dy
                local path = level:pathAt(cx, cy)
                local list = Jump.stretches(cx, cy, level.breakables, path, level:hard(cx, cy))
                for _, stretch in ipairs(list) do
                    for lap = -4, 4 do
                        for ulp = -12, 12 do
                            if stretch.parts then
                                local a = stretch.from + stretch.len + lap * TURN
                                a = a + ulp * 2.2e-16 * math.max(1, math.abs(a))
                                assert(#Jump.split(list, a, cx, cy, path) == #list, "taken for a gap")
                                joined = joined + 1
                            end
                        end
                    end
                end
            end
        end
    end
    assert(joined > 0, "no joined stretch was tried")
end })

return cases
