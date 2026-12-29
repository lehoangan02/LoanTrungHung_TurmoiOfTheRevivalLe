-- Where a ring is blocked, and which of those places the horse can jump. The ride and the colours on the ring both read
-- this, so the ring cannot promise what the horse will not do. It is judged on the path the horse rides (Ring.lua).
-- Angles are the level's `aim`: the horse stands at the ring's middle minus radius * (cos a, sin a).
local Map = require("Game.Levels.ThangLong.Map")
local Ring = require("Game.Levels.ThangLong.Ring")

local Jump = {}

local SAMPLES = 314
Jump.STEP = 2 * math.pi / SAMPLES -- under a pixel on the ring
-- Clear ground between two soft things shorter than this (radians, about 14 px) is no place to come down, so one jump
-- takes both
local LAND = 0.37

-- The fixed things near enough to matter: all of them, and those that cannot be jumped. hard: those the path bends
-- away from, which are never jumped either.
local function near(cx, cy, hard)
    local all, others = {}, {}
    local reach = Ring.RADIUS + 10
    local never = {}
    for _, r in ipairs(hard or {}) do never[r] = true end
    for _, r in ipairs(Map.solids) do
        if r.x < cx + reach and r.x + r.w > cx - reach and r.y < cy + reach and r.y + r.h > cy - reach then
            all[#all + 1] = r
            if not r.soft or never[r] then others[#others + 1] = r end
        end
    end
    return all, others
end

-- Every blocked stretch of the path, each { from, len, wood, tall, x1, x2 }: `from` is the last clear angle before it,
-- from + len the first clear one after it, x1 and x2 the horse's x there. `wood` marks those a jump clears: nothing in
-- the way but what is soft (wooden fences, and the thickets and bamboo at their ends), however long. `tall`: there is
-- bamboo to clear.
function Jump.stretches(cx, cy, breakables, path, hard)
    local solids, others = near(cx, cy, hard)
    local blocked, other, tall, clear = {}, {}, {}, nil
    local canRide, point = Map.canRide, Ring.point
    for i = 0, SAMPLES - 1 do
        local x, y = point(cx, cy, path, i * Jump.STEP)
        if not canRide(x, y, breakables, solids) then
            blocked[i] = true
            other[i] = not canRide(x, y, breakables, others)
            if not other[i] then
                for _, r in ipairs(solids) do
                    if (r.kind == "thicket" or r.kind == "bamboo") and x > r.x - 9 and x < r.x + r.w + 9
                        and y > r.y - 3 and y < r.y + r.h + 3 then
                        tall[i] = true
                    end
                end
            end
        else
            clear = i
        end
    end
    local list = {}
    if not clear then return list end
    local first, wood, high
    for n = 1, SAMPLES do -- once round, starting and ending on a clear sample
        local i = (clear + n) % SAMPLES
        if blocked[i] then
            if not first then first, wood, high = n, true, false end
            wood = wood and not other[i]
            high = high or tall[i] or false
        elseif first then
            local stretch = { from = ((clear + first - 1) % SAMPLES) * Jump.STEP, len = (n - first + 1) * Jump.STEP,
                wood = wood, tall = high }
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
    local one = { from = first.from, len = (last.from + last.len - first.from) % (2 * math.pi), wood = first.wood,
        parts = #parts > 1 and parts or nil }
    for _, part in ipairs(parts) do one.tall = one.tall or part.tall end
    one.x1 = Ring.point(cx, cy, path, one.from)
    one.x2 = Ring.point(cx, cy, path, one.from + one.len)
    return one
end

-- Make one of soft stretches with no room to land between them. `parts` keeps the pieces, since the horse can be
-- standing in such a gap.
function Jump.join(list, cx, cy, path)
    local i = 1
    while #list > 1 and i <= #list do
        local next = i % #list + 1
        local one, two = list[i], list[next]
        if one.wood and two.wood and (two.from - one.from - one.len) % (2 * math.pi) < LAND then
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
