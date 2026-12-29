-- The horse jumps wooden fences by itself, two jumps at a time, and the ring shows where
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Jump = require("Game.Levels.ThangLong.Jump")

local R, TURN = 38, 2 * math.pi
-- Where each wooden fence across the field stands, by its section
local FENCES = { [1] = 4.1, [2] = 6.25, [3] = 11.35, [5] = 17.0 }

local function open(ux, uy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1000
    if ux then level:startAt(ux, uy) end
    level.enemies, level.shots = { { x = 2000, y = 336 } }, {} -- someone far off, so the level is not already won
    return level
end

-- Put the horse on the ring round (cx, cy), at angle `aim`
local function on(level, cx, cy, aim)
    level.x, level.y, level.aim = cx - math.cos(aim) * R, cy - math.sin(aim) * R, aim
    level:follow(1)
end

-- The reported case: the ring crosses the end of the second fence, by its gap. The horse stands west of it.
local function atFenceEnd(level)
    local cx, cy = Map.at(6.25, 4.85)
    cx = cx - 20
    on(level, cx, cy, 0)
    return cx, cy, (Map.at(6.25, 0))
end

-- Ride with the keys until the condition holds, checking that the horse never snaps
local function ride(description, condition, key)
    local level = Driver.level("ThangLong")
    local x, y = level.x, level.y
    Driver.hold("f")
    Driver.holdUntil(key or "k", description, 6, function()
        assert((level.x - x) ^ 2 + (level.y - y) ^ 2 < 4.5 ^ 2, "the horse snapped")
        x, y = level.x, level.y
        return condition()
    end)
end

local function still(level)
    local x, y = level.x, level.y
    Driver.wait(0.3)
    return math.abs(level.x - x) + math.abs(level.y - y) < 0.01
end

-- Ride without the clock: `turn` radians in small pieces, each jump carried through at once. Returns the angle ridden
-- and the angle left at each jump.
local function gallop(level, way, turn)
    local ridden, jumps = 0, {}
    while ridden < turn - 1e-6 do
        local from = level.aim
        level:ride(way * math.min(0.1, turn - ridden))
        if level.leap then
            table.insert(jumps, from)
            while level.leap do level:fly(1 / 60) end
        end
        local moved = ((level.aim - from) * way) % TURN
        if moved > TURN - 0.01 then moved = 0 end
        if moved < 1e-6 then break end
        ridden = ridden + moved
    end
    return ridden, jumps
end

-- How many rides, with at most one jump in each, take the horse from (x, y) east of `goal`. nil if none do.
local function ridesEast(level, x, y, goal)
    local seen, queue, head = {}, { { x, y, 0 } }, 1
    local found
    local function visit(px, py, count)
        if px > goal then found = found or count end
        local key = math.floor(px / 12) * 1000 + math.floor(py / 12)
        if not seen[key] then
            seen[key] = true
            table.insert(queue, { px, py, count })
        end
    end
    while queue[head] and not found and queue[head][3] < 6 do
        local px, py, count = unpack(queue[head])
        head = head + 1
        for k = 0, 31 do
            local aim = k * TURN / 32
            local cx, cy = px + math.cos(aim) * R, py + math.sin(aim) * R
            if Map.dry(cx, cy) then
                local stretches = Jump.stretches(cx, cy, R, level.breakables)
                for way = -1, 1, 2 do
                    local stretch, off = Jump.ahead(stretches, aim, way)
                    for turn = 0.2, math.min(off or TURN, TURN), 0.2 do
                        local a = aim + way * turn
                        visit(cx - math.cos(a) * R, cy - math.sin(a) * R, count + 1)
                    end
                    if stretch and stretch.wood then
                        local exit = way > 0 and stretch.from + stretch.len or stretch.from
                        visit(cx - math.cos(exit) * R, cy - math.sin(exit) * R, count + 1)
                    end
                end
            end
            if found then break end
        end
    end
    return found
end

-- A circle and a start angle from which the horse runs into a thing of this kind first of all
local function facing(level, kind, list)
    for _, r in ipairs(list) do
        if r.kind == kind then
            local tx, ty = r.x + r.w / 2, r.y + r.h / 2
            for k = 0, 31 do
                for _, far in ipairs({ R - 6, R, R + 6 }) do
                    local cx, cy = tx + math.cos(k * TURN / 32) * far, ty + math.sin(k * TURN / 32) * far
                    for _, stretch in ipairs(Jump.stretches(cx, cy, R, level.breakables)) do
                        local aim = stretch.from - 0.15
                        local x, y = cx - math.cos(aim) * R, cy - math.sin(aim) * R
                        local a = stretch.from + 2.5 * Jump.STEP
                        local hx, hy = cx - math.cos(a) * R, cy - math.sin(a) * R
                        local _, off = Jump.ahead(Jump.stretches(cx, cy, R, level.breakables), aim, 1)
                        if Map.canRide(x, y, level.breakables) and math.abs(off - 0.15) < 0.01
                            and hx > r.x - 9 and hx < r.x + r.w + 9 and hy > r.y - 3 and hy < r.y + r.h + 3 then
                            return cx, cy, aim, stretch
                        end
                    end
                end
            end
        end
    end
    error("nowhere to ride into a " .. kind)
end

return {
    { "a ring over the end of a fence closes: the horse jumps it, the man inside dies, one jump is used", function()
        local level = open()
        local cx, cy = atFenceEnd(level)
        table.insert(level.enemies, { x = cx, y = cy })
        ride("the lap", function() return level.killed == 1 end)
        Driver.release("f")
        assert(level.jumps == 1, level.jumps .. " jumps left")
        assert(level.hearts == 3, "wounded")
    end },
    { "a ring across the middle of a fence uses both jumps", function()
        local level = open()
        local cx, cy = Map.at(6.25, 2.2)
        on(level, cx, cy, 0)
        table.insert(level.enemies, { x = cx, y = cy })
        ride("the lap", function() return level.killed == 1 end)
        Driver.release("f")
        assert(level.jumps == 0, level.jumps .. " jumps left")
    end },
    { "with no jump left the fence stops him", function()
        local level = open()
        local _, _, fence = atFenceEnd(level)
        level.jumps = 0
        ride("the fence", function() return level.x > fence - 20 and level.y < 290 end)
        Driver.wait(2)
        Driver.release("f")
        assert(level.x < fence and level.lap < 2.5 and not level.leap, "he got over")
    end },
    { "each jump comes back after five seconds, one after the other", function()
        local level = open()
        level.jumps = 0
        for _, at in ipairs({ { 4.8, 0 }, { 0.4, 1 }, { 4.6, 1 }, { 0.4, 2 } }) do
            Driver.wait(at[1])
            assert(level.jumps == at[2], level.jumps .. " jumps, not " .. at[2])
        end
        level.jumps = 1
        Driver.hold("f") -- riding or not
        Driver.wait(5.1)
        Driver.release("f")
        assert(level.jumps == 2, "nothing came back while riding")
    end },
    { "nothing but wooden fences can be jumped, and the spikes still wound", function()
        local level = open(27.6, 4.1) -- the gates and every stake are up
        level:shutFort(1)
        level.enemies = { { x = 2000, y = 336 } }
        local bar = Map.sections[2].bar
        table.insert(level.breakables, { kind = "bar", x = bar.x, y = bar.y, w = bar.w, h = bar.h })
        local kinds = { cuma = Map.solids, iron = Map.solids, wall = Map.solids, barricade = Map.solids, boulder = Map.solids,
            bamboo = Map.solids, thicket = Map.solids, crate = level.breakables, door = level.breakables, bar = level.breakables }
        for kind, list in pairs(kinds) do
            local cx, cy, aim, stretch = facing(level, kind, list)
            on(level, cx, cy, aim)
            level.jumps, level.hearts, level.safeFor = 2, 3, 0
            gallop(level, 1, 1)
            assert(level.jumps == 2 and not stretch.wood, "jumped a " .. kind)
            assert(math.abs(math.sin(level.aim - stretch.from)) < 0.03, "not stopped at the " .. kind)
            assert(level.hearts == (kind == "iron" and 2 or 3), kind .. ": " .. level.hearts .. " hearts")
        end
    end },
    { "no jump without a clear landing, nor along a fence", function()
        local level = open()
        local cx, cy, fence = atFenceEnd(level)
        table.insert(level.breakables, { kind = "crate", x = fence + 4, y = cy - 26, w = 16, h = 30 })
        local ridden = gallop(level, 1, TURN)
        assert(level.jumps == 2 and ridden < 2.5, "jumped onto a crate")
        level = open()
        cx, cy = Map.at(6.25, 2.2)
        on(level, cx - 29, cy, -math.pi / 2)
        ridden = gallop(level, 1, TURN)
        assert(level.jumps == 2 and ridden > 3.4 and ridden < 3.7, "a jump along the fence, ridden " .. ridden)
    end },
    { "letting go in mid-jump still lands him on the other side", function()
        local level = open()
        atFenceEnd(level)
        ride("the jump", function() return level.leap and level.leap.age > 0.05 end)
        Driver.release("f")
        local x, y = level.x, level.y
        for _ = 1, 60 do
            Driver.step()
            assert((level.x - x) ^ 2 + (level.y - y) ^ 2 < 4.5 ^ 2, "the horse snapped")
            x, y = level.x, level.y
        end
        assert(not level.leap and level.height == 0 and level.jumps == 1, "still in the air")
        assert(Map.canRide(x, y, level.breakables), "left inside the fence")
    end },
    { "cranking back and forth in mid-jump neither turns him back nor uses another jump", function()
        local level = open()
        atFenceEnd(level)
        ride("the jump", function() return level.leap end)
        Driver.release("k")
        local frames = 0
        while level.leap do
            Driver.hold(frames % 4 < 2 and "j" or "k")
            Driver.step()
            Driver.release("j")
            Driver.release("k")
            frames = frames + 1
            assert(level.jumps == 1, "another jump went")
        end
        Driver.release("f")
        assert(frames > 10 and Map.canRide(level.x, level.y, level.breakables), "left inside the fence")
    end },
    { "west of a fence, barred behind or not, he can always get back east", function()
        for number, ux in pairs(FENCES) do
            local level = open(ux + 1, 4.1)
            assert(number == 1 or level.barred[number], "no stakes in gap " .. number)
            local fence = Map.at(ux, 0)
            local top, bottom = Map.banks(fence)
            local places, most = 0, 0
            for x = fence - 80, fence - 13, 5 do
                for y = top - 32, bottom + 32, 7 do -- the dry ground and the mud either side
                    -- Only places a ring can have brought him to: its middle has to be on dry ground
                    local reached = false
                    for k = 0, 31 do
                        reached = reached or Map.dry(x + math.cos(k * TURN / 32) * R, y + math.sin(k * TURN / 32) * R)
                    end
                    if reached and Map.canRide(x, y, level.breakables) then
                        places = places + 1
                        local rides = ridesEast(level, x, y, fence + 9)
                        assert(rides, string.format("stuck at %d, %d by fence %d", x, y, number))
                        most = math.max(most, rides)
                    end
                end
            end
            assert(places > 150, "only " .. places .. " places tried")
            print(number, places, most)
            io.stdout:write(string.format("      fence %d: %d places, at most %d rides\n", number, places, most))
        end
    end },
    { "a jump back west and east again keeps the section reached", function()
        local level = open(7.4, 4.1)
        local cx, cy = Map.at(6.25, 2.2)
        on(level, cx, cy, math.pi)
        ride("him to be west", function() return level.x < cx - 15 and not level.leap end)
        Driver.release("f")
        Driver.release("k")
        Driver.wait(1)
        assert(level.section == 2 and level.barred[2], "the section went down")
        ride("him to be east", function() return level.x > cx + 15 and not level.leap end, "j")
        Driver.release("f")
        Driver.release("j")
        assert(level.jumps == 0 and level.section == 2, "jumps left " .. level.jumps)
    end },
    { "the ring's colours are what a ride then does, all over the map", function()
        local level = open(3, 4.1)
        level.strike = function() end -- so no crate breaks on the way round
        local tried, yellow, red = 0, 0, 0
        local ok, problem = pcall(function()
            for _ = 1, 3000 do
                local ux, uy = love.math.random() * 34, love.math.random() * 7 + 0.7
                local x, y = Map.at(ux, uy)
                local aim, way = love.math.random() * TURN, love.math.random() < 0.5 and 1 or -1
                if Map.canRide(x, y, level.breakables) and Map.dry(x + math.cos(aim) * R, y + math.sin(aim) * R) then
                    tried = tried + 1
                    level.x, level.y, level.aim, level.way = x, y, aim, way
                    level.riding, level.lap, level.jumps = true, way * 0.02, love.math.random(0, 2)
                    level.safeFor, level.leap = 1000, nil
                    local marks = level:marks()
                    local ridden, jumps = gallop(level, way, TURN - 0.05)
                    local place = string.format("at %.0f, %.0f aim %.2f way %d", x, y, aim, way)
                    local made = 0
                    for _, mark in ipairs(marks) do
                        if not mark.jump then
                            red = red + 1
                            local entry = way > 0 and mark.from or mark.from + mark.len
                            local off = ((entry - aim) * way) % TURN
                            if off < TURN - 0.1 then
                                assert(math.abs(ridden - off) < 0.05 or ridden < 0.05 and off > TURN - 0.05,
                                    place .. ": red at " .. off .. ", rode " .. ridden)
                            end
                            break
                        end
                        yellow = yellow + 1
                        made = made + 1
                    end
                    assert(#jumps == made, place .. ": " .. made .. " yellow, " .. #jumps .. " jumps")
                    if made == #marks then assert(ridden > TURN - 0.1, place .. ": stopped with nothing red, " .. ridden) end
                end
            end
        end)
        level.strike = nil
        assert(ok, problem)
        print(tried, yellow, red)
        assert(tried > 800 and yellow > 100 and red > 100, tried .. " tried, " .. yellow .. " yellow, " .. red .. " red")
    end },
    { "Retry and a later start begin with both jumps", function()
        Driver.openLevel("ThangLong")
        local level = Driver.level("ThangLong")
        level.jumps = 0
        level:startAt(7.4, 4.1)
        assert(level.jumps == 2)
        level.jumps = 0
        level:reset()
        assert(level.jumps == 2)
    end },
}
