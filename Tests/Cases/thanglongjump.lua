-- The horse jumps wooden fences by itself, two jumps at a time, and the ring shows where
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Jump = require("Game.Levels.ThangLong.Jump")
local Ring = require("Game.Levels.ThangLong.Ring")

local R, TURN = 38, 2 * math.pi
-- Where each wooden fence across the field stands, by its section
local FENCES = { [1] = 4.1, [2] = 6.25, [3] = 11.35, [5] = 17.0 }

-- The blocked stretches of the ring round (cx, cy), as the level judges them
local function stretchesAt(level, cx, cy) return level:stretches(cx, cy) end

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

-- The places one ring from (px, py) can leave the horse: along the ride to the first thing in the way, and past it if he
-- can jump it. k 0 to 31 is the direction of the ring's middle, those furthest east first.
local function ringFrom(level, px, py, k, visit)
    local aim = (k % 2 == 1 and (k + 1) / 2 or -k / 2) * TURN / 32
    local cx, cy = px + math.cos(aim) * R, py + math.sin(aim) * R
    if not Map.dry(cx, cy) then return end
    local stretches, path = stretchesAt(level, cx, cy), level:pathAt(cx, cy)
    for way = -1, 1, 2 do
        local stretch, off = Jump.ahead(stretches, aim, way)
        for turn = 0.2, math.min(off or TURN, TURN), 0.2 do
            visit(Ring.point(cx, cy, path, aim + way * turn))
        end
        if stretch and level:canLeap(stretch, way) then
            visit(Ring.point(cx, cy, path, way > 0 and stretch.from + stretch.len or stretch.from))
        end
    end
end

-- How many rides, with at most one jump in each, take the horse from (x, y) east of `goal`. nil if six do not.
-- First it just takes the first ring that gains ground, which settles nearly every place cheaply. Where that fails, it
-- searches every ring from every place reached.
local function ridesEast(level, x, y, goal)
    local px, py = x, y
    for rides = 1, 6 do
        local bx, by = px + 20, nil
        for k = 0, 31 do
            ringFrom(level, px, py, k, function(qx, qy)
                if qx > bx then bx, by = qx, qy end
            end)
            if by then break end
        end
        if not by then break end
        if bx > goal then return rides end
        px, py = bx, by
    end

    local seen, queue, head, found = {}, { { x, y, 0 } }, 1, nil
    while queue[head] and not found and queue[head][3] < 6 do
        local fx, fy, count = unpack(queue[head])
        head = head + 1
        for k = 0, 31 do
            ringFrom(level, fx, fy, k, function(qx, qy)
                if qx > goal then found = found or count + 1 end
                local key = math.floor(qx / 12) * 1000 + math.floor(qy / 12)
                if not seen[key] then
                    seen[key] = true
                    table.insert(queue, { qx, qy, count + 1 })
                end
            end)
            if found then break end
        end
    end
    return found
end

-- A circle and a start angle from which the horse runs into a thing of this kind first of all
local function facing(level, kind, list)
    for _, r in ipairs(list) do
        if r.kind == kind and not r.soft then
            local tx, ty = r.x + r.w / 2, r.y + r.h / 2
            for k = 0, 31 do
                for _, far in ipairs({ R - 6, R, R + 6 }) do
                    local cx, cy = tx + math.cos(k * TURN / 32) * far, ty + math.sin(k * TURN / 32) * far
                    for _, stretch in ipairs(stretchesAt(level, cx, cy)) do
                        local aim = stretch.from - 0.15
                        local x, y = cx - math.cos(aim) * R, cy - math.sin(aim) * R
                        local a = stretch.from + 2.5 * Jump.STEP
                        local hx, hy = cx - math.cos(a) * R, cy - math.sin(a) * R
                        local _, off = Jump.ahead(stretchesAt(level, cx, cy), aim, 1)
                        if Map.canRide(x, y, level.breakables) and math.abs(off - 0.15) < 0.01
                            and Map.blocks(r, hx, hy) then
                            -- and the ring the game gives a horse there is this one
                            level.x, level.y, level.aim, level.geo = x, y, aim, nil
                            local mx, my = level:center()
                            if math.abs(mx - cx) + math.abs(my - cy) < 0.1 and level.aim == aim then
                                return cx, cy, aim, stretch
                            end
                        end
                    end
                end
            end
        end
    end
    error("nowhere to ride into a " .. kind)
end

-- A horse on either side of the barred fence by section `number`, with a ring that crosses its wall
local function atBarred(number)
    local level = open(FENCES[number] + 1, 4.1)
    level.enemies = { { x = 2000, y = 336 } }
    local cx, cy = Map.at(FENCES[number], 2.2) -- south of every one of these gaps
    return level, cx, cy
end

local cases = {
    { "a ring over the end of a fence closes: the horse jumps it, the man inside dies, one jump is used", function()
        local level = open()
        local cx, cy = atFenceEnd(level)
        table.insert(level.enemies, { x = cx, y = cy })
        ride("the lap", function() return level.killed == 1 end)
        Driver.release("f")
        assert(level.jumps == 1, level.jumps .. " jumps left")
        assert(Driver.life(level) == 6, "wounded")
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
    { "the spikes, the groves, their thickets and the closing stakes are never jumped, and the spikes still wound", function()
        local level = open(27.6, 4.1) -- the gates and every stake are up
        level.enemies = { { x = 2000, y = 336 } }
        local bar = Map.sections[2].bar
        table.insert(level.breakables, { kind = "bar", x = bar.x, y = bar.y, w = bar.w, h = bar.h })
        -- Walls and shut gates the path bends away from instead (thanglongbend). The bamboo and thickets here are the
        -- ones that do not belong to a wooden fence.
        -- Crossed stakes, boulders, crates and barricades take two jumps (thanglongjumphigh)
        local kinds = { iron = Map.solids, bamboo = Map.solids, thicket = Map.solids, bar = level.breakables }
        for kind, list in pairs(kinds) do
            local cx, cy, aim, stretch = facing(level, kind, list)
            on(level, cx, cy, aim)
            level.jumps, level.hearts, level.armor, level.safeFor = 2, 3, 0, 0
            gallop(level, 1, 1)
            assert(level.jumps == 2 and not stretch.can, "jumped a " .. kind)
            assert(math.abs(math.sin(level.aim - stretch.from)) < 0.03, "not stopped at the " .. kind
                .. string.format(" %.2f %.2f at %.0f %.0f c %.0f %.0f aim %.2f", level.aim, stretch.from, level.x, level.y, cx, cy, aim))
            assert(level.hearts == (kind == "iron" and 2 or 3), kind .. ": " .. level.hearts .. " hearts")
        end
    end },
    { "no jump without a clear landing, but one however long, even along a fence", function()
        local level = open()
        local cx, cy, fence = atFenceEnd(level)
        table.insert(level.breakables, { kind = "bar", x = fence + 4, y = cy - 26, w = 16, h = 30 })
        local ridden = gallop(level, 1, TURN)
        assert(level.jumps == 2 and ridden < 2.5, "jumped onto closing stakes")
        level = open()
        cx, cy = Map.at(6.25, 2.2)
        on(level, cx - 29, cy, -math.pi / 2)
        ridden = gallop(level, 1, TURN)
        assert(level.jumps == 1 and ridden > TURN - 0.1, "not jumped along the fence, ridden " .. ridden)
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
    { "before the stakes drop, a ring through the gap still closes back west over the fence", function()
        local level = open()
        local cx, cy = atFenceEnd(level)
        table.insert(level.enemies, { x = cx, y = cy })
        ride("the lap the other way", function() return level.killed == 1 end, "j")
        Driver.release("f")
        Driver.release("j")
        assert(level.jumps == 1 and Driver.life(level) == 6, level.jumps .. " jumps left")
    end },
    { "the first fence and the lone fence are jumped both ways, whatever is barred", function()
        local level = open(19, 4.1)
        for _, at in ipairs({ { 4.1, 2.5 }, { 8.92, 4.1 } }) do
            local cx, cy = Map.at(at[1], at[2])
            for _, aim in ipairs({ 0, math.pi }) do -- from the west, and from the east
                on(level, cx, cy, aim)
                level.jumps = 2
                local _, jumps = gallop(level, 1, 2.5)
                assert(#jumps == 1, #jumps .. " jumps at " .. at[1] .. " from " .. aim)
            end
        end
    end },
    { "the ring turns red as soon as the stakes drop", function()
        local level = open()
        local cx, cy = Map.at(6.25, 2.2)
        on(level, cx, cy, math.pi) -- east of the fence, not yet barred
        level.section = 2
        assert(#level:marks() == 2, "the ring does not cross twice")
        for _, mark in ipairs(level:marks()) do assert(mark.jump, "red before the stakes") end
        level:enterSections()
        assert(level.barred[2], "no stakes")
        for _, mark in ipairs(level:marks()) do assert(not mark.jump, "still yellow") end
    end },
    { "a jump back west and east again keeps the section reached", function()
        local level, cx, cy = atBarred(2)
        on(level, cx, cy, 0) -- west of the barred fence, however he got there
        ride("him to be east", function() return level.x > cx + 15 and not level.leap end)
        Driver.release("f")
        Driver.release("k")
        assert(level.jumps == 1 and level.section == 2 and level.barred[2], "jumps left " .. level.jumps)
    end },
    { "the ring's colours are what a ride then does, all over the map", function()
        for _, start in ipairs({ 3, 19 }) do -- no gap barred, then every one
        local level = open(start, 4.1)
        local strike = level.strike
        level.strike = function() end -- so no crate breaks on the way round
        local tried, yellow, red = 0, 0, 0
        local ok, problem = pcall(function()
            for _ = 1, 4000 do
                local ux, uy = love.math.random() * 34, love.math.random() * 7 + 0.7
                local x, y = Map.at(ux, uy)
                local aim, way = love.math.random() * TURN, love.math.random() < 0.5 and 1 or -1
                if Map.canRide(x, y, level.breakables) and Map.dry(x + math.cos(aim) * R, y + math.sin(aim) * R) then
                    tried = tried + 1
                    level.x, level.y, level.aim, level.way = x, y, aim, way
                    level.riding, level.lap, level.jumps = true, way * 0.02, love.math.random(0, 2)
                    level.safeFor, level.leap = 1000, nil
                    local marks = level:marks()
                    aim = level.aim -- beside a wall or a gate the ring is moved to where it can close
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
        level.strike = strike
        assert(ok, problem)
        print(tried, yellow, red)
        assert(tried > 800 and yellow > 100 and red > 100, tried .. " tried, " .. yellow .. " yellow, " .. red .. " red")
        end
    end },
    { "while aiming, the nearest colour is what riding to it does, barred or not", function()
        for _, start in ipairs({ 3, 19 }) do
            local level = open(start, 4.1)
            local strike = level.strike
            level.strike = function() end
            local seen = { [true] = 0, [false] = 0 }
            for _ = 1, 4000 do
                local x, y = Map.at(love.math.random() * 20 + 2, love.math.random() * 7 + 0.7)
                local aim = love.math.random() * TURN
                if Map.canRide(x, y, level.breakables) and Map.dry(x + math.cos(aim) * R, y + math.sin(aim) * R) then
                    level.x, level.y, level.aim, level.riding, level.lap, level.jumps, level.leap = x, y, aim, false, 0, 2, nil
                    local near, far, way
                    local marks = level:marks()
                    aim = level.aim
                    for _, mark in ipairs(marks) do
                        for side = -1, 1, 2 do
                            local d = Jump.distance(mark, aim, side)
                            if not far or d < far then near, far, way = mark, d, side end
                        end
                    end
                    if near then
                        level.riding = true
                        local _, jumps = gallop(level, way, far + 0.15)
                        assert((#jumps > 0) == near.jump, string.format("at %.0f, %.0f aim %.2f: %s, %d jumps", x, y,
                            aim, near.jump and "yellow" or "red", #jumps))
                        seen[near.jump] = seen[near.jump] + 1
                    end
                end
            end
            level.strike = strike
            assert(seen[true] > 100 and seen[false] > 100, seen[true] .. " yellow, " .. seen[false] .. " red")
        end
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

for number, ux in pairs(FENCES) do
    if number > 1 then -- the first has no stakes
        table.insert(cases, { "stakes down, the fence by section " .. number .. " cannot be jumped back west", function()
            local level, cx, cy = atBarred(number)
            assert(level.barred[number], "no stakes")
            for _, way in ipairs({ -1, 1 }) do
                on(level, cx, cy, math.pi) -- east of it
                level.jumps, level.riding = 2, false
                for _, mark in ipairs(level:marks()) do assert(not mark.jump, "yellow while aiming") end
                level.riding, level.way, level.lap = true, way, way * 0.02
                for _, mark in ipairs(level:marks()) do assert(not mark.jump, "yellow while riding " .. way) end
                local _, jumps = gallop(level, way, TURN)
                assert(#jumps == 0 and level.jumps == 2 and level.x > cx, "got back over, going " .. way)
            end
            -- From the west the ring crosses it twice: over once, and then stopped
            for _, way in ipairs({ -1, 1 }) do
                on(level, cx, cy, 0)
                level.jumps, level.riding, level.way, level.lap = 2, false, way, 0
                local yellow = 0
                for _, mark in ipairs(level:marks()) do yellow = yellow + (mark.jump and 1 or 0) end
                assert(yellow == 1, yellow .. " yellow while aiming")
                level.riding = true
                local _, jumps = gallop(level, way, TURN)
                assert(#jumps == 1 and level.x > cx, #jumps .. " jumps from the west, going " .. way)
            end
        end })
    end
    table.insert(cases, { "west of the fence by section " .. number .. ", barred behind or not, he can get back east", function()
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
        io.stdout:write(string.format("      fence %d: %d places, at most %d rides found\n", number, places, most))
    end })
end

return cases
