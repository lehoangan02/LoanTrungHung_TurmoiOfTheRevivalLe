-- Where a ring is blocked, and which of those places the horse can jump. The ride and the colours on the ring both read
-- this, so the ring cannot promise what the horse will not do. It is judged on the path the horse rides (Ring.lua).
-- A jump over what is soft (wooden fences and what grows at their ends) costs one. A stretch holding anything in
-- Map.HIGH costs two, whatever else soft is in it.
-- Angles are the level's `aim`: the horse stands at the ring's middle minus radius * (cos a, sin a).
local Map = require("Game.Levels.ThangLong.Map")
local Ring = require("Game.Levels.ThangLong.Ring")

local Jump = {}

local SAMPLES = 314
Jump.STEP = 2 * math.pi / SAMPLES -- under a pixel on the ring
-- Clear ground between two soft things shorter than this (radians, about 14 px) is no place to come down, so one jump
-- takes both
local LAND = 0.37

-- The fixed things near enough to matter: all of them, those that are never jumped, and those that take two jumps.
-- hard: those the path bends away from, which are never jumped either.
local function near(cx, cy, hard)
    local all, others, high = {}, {}, {}
    local reach = Ring.RADIUS + 20
    local never = {}
    for _, r in ipairs(hard or {}) do never[r] = true end
    for _, r in ipairs(Map.solids) do
        if r.x < cx + reach and r.x + r.w > cx - reach and r.y < cy + reach and r.y + r.h > cy - reach then
            all[#all + 1] = r
            if never[r] or not (r.soft or Map.HIGH[r.kind]) then others[#others + 1] = r end
            if Map.HIGH[r.kind] then high[#high + 1] = r end
        end
    end
    return all, others, high
end

-- Every blocked stretch of the path, each { from, len, can, cost, tall, x1, x2 }: `from` is the last clear angle before
-- it, from + len the first clear one after it, x1 and x2 the horse's x there. `can` marks those a jump clears, however
-- long: nothing in the way but what is soft or in Map.HIGH. `cost`: the jumps it takes. `tall`: he has to go high.
function Jump.stretches(cx, cy, breakables, path, hard, hardThings)
    local solids, others, highSolids = near(cx, cy, hard)
    -- Of the things that come and go: crates take two jumps, gates and barred gaps are never jumped
    local never, fixed, crates = {}, {}, {}
    for _, r in ipairs(hardThings or {}) do never[r] = true end
    for _, r in ipairs(breakables) do
        if never[r] or not Map.HIGH[r.kind] then fixed[#fixed + 1] = r else crates[#crates + 1] = r end
    end
    local blocked, other, high, tall, clear = {}, {}, {}, {}, nil
    local canRide, point, blocks = Map.canRide, Ring.point, Map.blocks
    for i = 0, SAMPLES - 1 do
        local x, y = point(cx, cy, path, i * Jump.STEP)
        if not canRide(x, y, breakables, solids) then
            blocked[i] = true
            other[i] = not canRide(x, y, fixed, others)
            if not other[i] then
                high[i] = not canRide(x, y, crates, highSolids)
                for _, r in ipairs(solids) do
                    if (r.kind == "thicket" or r.kind == "bamboo") and blocks(r, x, y) then tall[i] = true end
                end
            end
        else
            clear = i
        end
    end
    local list = {}
    if not clear then return list end
    local first, can, two, up
    for n = 1, SAMPLES do -- once round, starting and ending on a clear sample
        local i = (clear + n) % SAMPLES
        if blocked[i] then
            if not first then first, can, two, up = n, true, false, false end
            can = can and not other[i]
            two = two or high[i] or false
            up = up or tall[i] or false
        elseif first then
            local stretch = { from = ((clear + first - 1) % SAMPLES) * Jump.STEP, len = (n - first + 1) * Jump.STEP,
                can = can, cost = two and 2 or 1, tall = up or two }
            stretch.x1 = point(cx, cy, path, stretch.from)
            stretch.x2 = point(cx, cy, path, stretch.from + stretch.len)
            list[#list + 1] = stretch
            first = nil
        end
    end
    return Jump.join(list, cx, cy, path)
end

-- One stretch from `parts` (each a stretch), taken in order
local function made(parts, cx, cy, path)
    local first, last = parts[1], parts[#parts]
    local one = { from = first.from, len = (last.from + last.len - first.from) % (2 * math.pi), can = first.can,
        cost = 1, parts = #parts > 1 and parts or nil }
    for _, part in ipairs(parts) do
        one.tall = one.tall or part.tall
        one.cost = math.max(one.cost, part.cost)
    end
    one.x1 = Ring.point(cx, cy, path, one.from)
    one.x2 = Ring.point(cx, cy, path, one.from + one.len)
    return one
end

-- Make one of jumpable stretches with no room to land between them. `parts` keeps the pieces, since the horse can be
-- standing in such a gap.
function Jump.join(list, cx, cy, path)
    local i = 1
    while #list > 1 and i <= #list do
        local next = i % #list + 1
        local one, two = list[i], list[next]
        if one.can and two.can and (two.from - one.from - one.len) % (2 * math.pi) < LAND then
            local parts = {}
            for _, part in ipairs(one.parts or { one }) do parts[#parts + 1] = part end
            for _, part in ipairs(two.parts or { two }) do parts[#parts + 1] = part end
            list[i] = made(parts, cx, cy, path)
            table.remove(list, next)
            if next < i then i = i - 1 end
        else
            i = i + 1
        end
    end
    return list
end

-- The stretches as they are for a horse standing at angle `a`. In a gap between joined pieces he has one of them behind
-- him and one ahead, each a jump of its own.
function Jump.split(list, a, cx, cy, path)
    for i, stretch in ipairs(list) do
        if stretch.parts and (a - stretch.from) % (2 * math.pi) < stretch.len then
            local before, after = {}, {}
            for _, part in ipairs(stretch.parts) do
                local past = (a - part.from) % (2 * math.pi)
                if past < part.len then return list end -- not in a gap
                local side = (part.from - stretch.from) % (2 * math.pi) < (a - stretch.from) % (2 * math.pi)
                    and before or after
                side[#side + 1] = part
            end
            -- He has just landed at the very end, and rounding still counts him inside: not in a gap either
            if #before == 0 or #after == 0 then return list end
            local out = {}
            for k, other in ipairs(list) do
                if k ~= i then out[#out + 1] = other end
            end
            out[#out + 1] = made(before, cx, cy, path)
            out[#out + 1] = made(after, cx, cy, path)
            return out
        end
    end
    return list
end

-- How far round from angle `a`, going `way` (1 or -1), the horse meets a stretch
function Jump.distance(stretch, a, way)
    local entry = way > 0 and stretch.from or stretch.from + stretch.len
    local off = ((entry - a) * way) % (2 * math.pi)
    return off > 2 * math.pi - 1.5 * Jump.STEP and 0 or off
end

-- The first stretch he meets, and how far off it is
function Jump.ahead(stretches, a, way)
    local first, off
    for _, stretch in ipairs(stretches) do
        local far = Jump.distance(stretch, a, way)
        if not off or far < off then first, off = stretch, far end
    end
    return first, off
end

return Jump
