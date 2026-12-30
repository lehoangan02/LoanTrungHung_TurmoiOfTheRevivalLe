-- Crossed stakes, boulders, crates and barricades are jumped for two jumps at once. What stops the horse is the drawn
-- base of each thing, and the way between the stacks of crates takes a whole ring.
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Art = require("Game.Levels.ThangLong.Art")
local Jump = require("Game.Levels.ThangLong.Jump")
local Ring = require("Game.Levels.ThangLong.Ring")

local R, TURN = 38, 2 * math.pi

local function open(ux, uy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1e6
    if ux then level:startAt(ux, uy) end
    level.enemies, level.shots = { { x = 2000, y = 336 } }, {}
    return level
end

-- Ride `turn` radians, jumps and all. Returns the angle ridden, the jumps made and the greatest height reached.
local function gallop(level, way, turn)
    local ridden, jumps, high = 0, 0, 0
    level.riding, level.way, level.lap = true, way, way * 0.02
    while ridden < turn - 1e-6 do
        local from = level.aim
        level:ride(way * math.min(0.05, turn - ridden))
        if level.leap then
            jumps = jumps + 1
            while level.leap do
                level:fly(1 / 60)
                high = math.max(high, level.height)
            end
        end
        local moved = ((level.aim - from) * way) % TURN
        if moved > TURN - 0.01 then moved = 0 end
        if moved < 1e-6 then break end
        ridden = ridden + moved
    end
    return ridden, jumps, high
end

-- A ring and a place on it from which the horse meets, first and only, things of this kind: the one stretch he meets is
-- made of nothing else
local function meet(level, kind)
    local list = (kind == "crate") and level.breakables or Map.solids
    local only = {}
    for _, r in ipairs(list) do
        if r.kind == kind then only[#only + 1] = r end
    end
    for _, r in ipairs(only) do
        for k = 0, 31 do
            for _, far in ipairs({ R - 16, R - 8, R, R + 8 }) do
                local cx = r.x + r.w / 2 + math.cos(k * TURN / 32) * far
                local cy = r.y + r.h / 2 + math.sin(k * TURN / 32) * far
                for _, stretch in ipairs(Map.dry(cx, cy) and level:stretches(cx, cy) or {}) do
                    local aim = stretch.from - 0.2
                    local x, y = cx - math.cos(aim) * R, cy - math.sin(aim) * R
                    level.x, level.y, level.aim, level.geo = x, y, aim, nil
                    local mx, my = level:center()
                    local path = select(3, level:ringNow())
                    local pure = stretch.can and stretch.cost == 2 and math.abs(mx - cx) + math.abs(my - cy) < 0.1
                        and level.aim == aim and Map.canRide(x, y, level.breakables)
                    for a = stretch.from + Jump.STEP, stretch.from + stretch.len - Jump.STEP / 2, Jump.STEP do
                        local px, py = Ring.point(cx, cy, path, a)
                        if not Map.canRide(px, py, level.breakables) and not (Map.hit(only, px, py, 0)
                            or (function() for _, one in ipairs(only) do if Map.blocks(one, px, py) then return true end end end)()) then
                            pure = false
                        end
                    end
                    if pure then
                        local _, off = Jump.ahead(level:stretches(cx, cy, path), aim, 1)
                        if off and math.abs(off - 0.2) < 0.01 then return cx, cy, aim, stretch end
                    end
                end
            end
        end
    end
    error("nowhere to jump a " .. kind)
end

local function put(level, cx, cy, aim, jumps)
    level.x, level.y, level.aim, level.geo, level.leap = cx - math.cos(aim) * R, cy - math.sin(aim) * R, aim, nil, nil
    level.jumps, level.hearts = jumps, 3
    level:follow(1)
end

local cases = {}
local function case(name, run) table.insert(cases, { name, run }) end

for _, kind in ipairs({ "cuma", "boulder", "crate", "barricade" }) do
    case("a high jump over a " .. kind .. " costs two jumps, and with one left he is stopped there", function()
        local level = open(27.6, 4.1)
        if kind ~= "barricade" then level = open() end
        local cx, cy, aim, stretch = meet(level, kind)
        local turn = 0.2 + stretch.len + 0.1
        put(level, cx, cy, aim, 2)
        local marks = level:marks()
        assert(marks[1] and marks[1].jump and marks[1].cost == 2, "not marked as two jumps")
        local ridden, jumps, high = gallop(level, 1, turn)
        assert(jumps == 1 and level.jumps == 0 and ridden > turn - 0.01, jumps .. " jumps, ridden " .. ridden)
        assert(high > 44 and high <= 45, "not as high as the high jump: " .. high)
        assert(Map.canRide(level.x, level.y, level.breakables), "came down on it")
        put(level, cx, cy, aim, 1)
        assert(not level:marks()[1].jump, "coloured with one jump left")
        local stops = level:ringMarks().stops
        ridden, jumps = gallop(level, 1, turn)
        assert(jumps == 0 and level.jumps == 1 and math.abs(ridden - 0.2) < 0.03, jumps .. " jumps, ridden " .. ridden)
        assert(#stops > 0, "no cross")
    end)
end

case("a stretch with a crate and a fence in it costs two in all, and one with spikes in it is never jumped", function()
    local level = open()
    local fence = (Map.at(6.25, 0))
    local cy = Map.banks(fence) + 110 -- the ring crosses the fence twice, well south of its thicket
    local cx = fence - 25
    local path = level:pathAt(cx, cy)
    local one = level:stretches(cx, cy, path)[1]
    assert(one and one.can and one.cost == 1, "the fence alone is not one jump")
    local x, y = Ring.point(cx, cy, path, one.from + one.len + 0.12) -- just past where he lands
    local crate = { kind = "crate", x = x - 12, y = y - 12, w = 24, h = 24 } -- too deep in to be bent round
    table.insert(level.breakables, crate)
    level.changes = level.changes + 1
    local joined
    for _, stretch in ipairs(level:stretches(cx, cy, path)) do
        if stretch.from == one.from then joined = stretch end
    end
    assert(joined and joined.can and joined.cost == 2 and joined.len > one.len, "not one stretch of two jumps")
    crate.kind = "bar" -- and with something never jumped in it
    level.changes = level.changes + 1
    for _, stretch in ipairs(level:stretches(cx, cy, path)) do
        assert(stretch.from ~= one.from or not stretch.can, "jumped onto closing stakes")
    end
end)

case("orange and yellow: a fence is one jump, stakes are two", function()
    local level = open()
    local cx, cy, aim = meet(level, "cuma")
    put(level, cx, cy, aim, 2)
    assert(level:marks()[1].cost == 2)
    cx, cy = Map.at(6.25, 2.2)
    put(level, cx, cy, 0, 2)
    for _, mark in ipairs(level:marks()) do assert(mark.cost == 1) end
end)

-- A ring and a place on it from which the first thing he meets is a stretch he can jump for one, with bamboo in it or not
local function ahead(level, tall)
    local fence = (Map.at(6.25, 0))
    local top = Map.banks(fence)
    for dx = -30, 30, 5 do
        for cy = math.floor(top), math.floor(top) + 130, 3 do
            local cx = fence + dx
            for _, stretch in ipairs(Map.dry(cx, cy) and level:stretches(cx, cy) or {}) do
                if stretch.can and stretch.cost == 1 and (stretch.tall and true or false) == tall then
                    local aim = stretch.from - 0.2
                    put(level, cx, cy, aim, 2)
                    local mx, my = level:center()
                    local x, y = level.x, level.y
                    if math.abs(mx - cx) + math.abs(my - cy) < 0.1 and level.aim == aim and Map.canRide(x, y, level.breakables) then
                        local _, off = Jump.ahead(level:stretches(cx, cy, select(3, level:ringNow())), aim, 1)
                        if off and math.abs(off - 0.2) < 0.01 then return cx, cy, aim, stretch end
                    end
                end
            end
        end
    end
    error("nowhere to jump")
end

-- The height half way through the next jump, where the arc is at its top
local function top(level)
    level.riding, level.way, level.lap = true, 1, 0.02
    for _ = 1, 40 do
        level:ride(0.02)
        if level.leap then
            level:fly(level.leap.time / 2)
            return level.height
        end
    end
    error("no jump")
end

case("heights: 18 over a wooden fence, 30 with bamboo, 45 for two jumps, with bamboo or without", function()
    local function near(a, b) return math.abs(a - b) < 1e-6 end
    local level = open()
    ahead(level, false)
    assert(near(top(level), 18) and level.jumps == 1, "fence: " .. level.height)
    level = open()
    local cx, cy, aim = ahead(level, true)
    assert(near(top(level), 30) and level.jumps == 1, "bamboo: " .. level.height)
    level = open()
    cx, cy, aim = meet(level, "cuma")
    put(level, cx, cy, aim, 2)
    assert(near(top(level), 45) and level.jumps == 0, "stakes: " .. level.height)
    -- Bamboo and a crate just past where he would land, in one stretch
    level = open()
    local one
    cx, cy, aim, one = ahead(level, true)
    local path = select(3, level:ringNow())
    local x, y = Ring.point(cx, cy, path, one.from + one.len + 0.12)
    table.insert(level.breakables, { kind = "crate", x = x - 12, y = y - 12, w = 24, h = 24 })
    level.changes = level.changes + 1
    put(level, cx, cy, aim, 2)
    assert(near(top(level), 45) and level.jumps == 0, "bamboo and a crate: " .. level.height)
end)

-- Draw one thing alone, and find the edges of what is opaque in the lowest `rows` pixels above its front edge (all of it
-- with rows nil)
local function drawn(r, rows)
    local margin = 100
    local size = math.max(r.w, r.h) + 2 * margin
    local canvas = love.graphics.newCanvas(size, size, { dpiscale = 1 })
    love.graphics.push("all")
    love.graphics.reset()
    love.graphics.setCanvas(canvas)
    love.graphics.translate(margin - r.x, margin - r.y)
    for _, piece in ipairs(Art.pieces(r)) do piece.draw() end
    love.graphics.pop()
    local picture = canvas:newImageData()
    local left, right, bottom = math.huge, -math.huge, -math.huge
    for py = 0, size - 1 do
        local y = py + r.y - margin
        for px = 0, size - 1 do
            if select(4, picture:getPixel(px, py)) > 0.5 then
                local x = px + r.x - margin
                bottom = math.max(bottom, y + 1)
                if not rows or y >= r.y + r.h - rows then left, right = math.min(left, x), math.max(right, x + 1) end
            end
        end
    end
    return left, right, bottom
end

case("what stops the horse is the drawn base of each thing, and he stops 3 px from it", function()
    local level = open(19, 4.1)
    level:shutFort(1)
    local kinds = {}
    for _, list in ipairs({ Map.solids, level.breakables }) do
        for _, r in ipairs(list) do kinds[r.kind] = kinds[r.kind] or r end
    end
    -- Bamboo and the closing stakes spread above the ground, so only their feet count
    local FEET = { bamboo = 6, bar = 9 }
    local bad = {}
    for _, kind in ipairs({ "wood", "iron", "cuma", "boulder", "crate", "barricade", "wall", "door", "bar", "bamboo" }) do
        local r = assert(kinds[kind], "no " .. kind)
        local left, right, bottom = drawn(r, FEET[kind])
        io.stdout:write(string.format("      %s: drawn %+.0f %+.0f, base %+.0f\n", kind, left - r.x,
            right - r.x - r.w, bottom - r.y - r.h))
        if math.abs(left - r.x) > 2 or math.abs(right - r.x - r.w) > 2 or math.abs(bottom - r.y - r.h) > 2 then
            bad[#bad + 1] = kind
        end
        local y = r.y + r.h / 2
        assert(Map.blocks(r, r.x - 2.9, y) and not Map.blocks(r, r.x - 3.1, y), kind .. " side")
        assert(Map.blocks(r, r.x + 1, r.y - 2.9) and not Map.blocks(r, r.x + 1, r.y - 3.1), kind .. " back")
    end
    assert(#bad == 0, "not as drawn: " .. table.concat(bad, ", "))
    -- A thicket is drawn as three clumps of bamboo, which reach further than it does
    for _, r in ipairs(Map.solids) do
        if r.kind == "thicket" then assert(r.w <= 2 * (9 + 8), "a thicket wider than its bamboo") end
    end
end)

case("the way between the crates is 90 px, and a whole ring rides in it with nothing marked", function()
    local level = open(19, 4.1)
    local top, bottom, x1, x2 = -math.huge, math.huge, math.huge, -math.huge
    local _, middle = Map.at(0, 4.1)
    for _, r in ipairs(level.breakables) do
        if r.kind == "crate" then
            x1, x2 = math.min(x1, r.x), math.max(x2, r.x + r.w)
            if r.y < middle then top = math.max(top, r.y + r.h) else bottom = math.min(bottom, r.y) end
        end
    end
    assert(bottom - top == 90, "a way of " .. (bottom - top))
    for cx = x1, x2, 4 do
        local cy = (top + bottom) / 2
        put(level, cx, cy, 0, 0)
        assert(#level:marks() == 0, "marked at " .. cx)
        local ridden = gallop(level, 1, TURN - 0.05)
        assert(ridden > TURN - 0.1, "stopped at " .. cx)
    end
end)

return cases
