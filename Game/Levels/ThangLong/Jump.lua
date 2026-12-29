-- Where a ring is blocked, and which of those places the horse can jump. The ride and the colours on the ring both read
-- this, so the ring cannot promise what the horse will not do.
-- Angles are the level's `aim`: the horse stands at the ring's middle minus radius * (cos a, sin a).
local Map = require("Game.Levels.ThangLong.Map")

local Jump = {}

local SAMPLES = 314
Jump.STEP = 2 * math.pi / SAMPLES -- under a pixel on the ring
-- The longest stretch of ring, in radians, that counts as a jump (76 pixels on a ring of 38). A fence met square on
-- takes about 0.7. Longer than this and the ring runs along the fence.
Jump.MAX_ARC = 2.0

-- The fixed things near enough to matter, with and without the wooden fences
local function near(cx, cy, radius)
    local all, others = {}, {}
    local reach = radius + 10
    for _, r in ipairs(Map.solids) do
        if r.x < cx + reach and r.x + r.w > cx - reach and r.y < cy + reach and r.y + r.h > cy - reach then
            all[#all + 1] = r
            if r.kind ~= "wood" then others[#others + 1] = r end
        end
    end
    return all, others
end

-- Every blocked stretch of the ring, each { from, len, wood }: `from` is the last clear angle before it, from + len the
-- first clear one after it. `wood` marks those a jump clears: nothing but wooden fence in the way, and not too long.
function Jump.stretches(cx, cy, radius, breakables)
    local solids, others = near(cx, cy, radius)
    local blocked, other, clear = {}, {}, nil
    for i = 0, SAMPLES - 1 do
        local a = i * Jump.STEP
        local x, y = cx - math.cos(a) * radius, cy - math.sin(a) * radius
        if not Map.canRide(x, y, breakables, solids) then
            blocked[i] = true
            other[i] = not Map.canRide(x, y, breakables, others)
        else
            clear = i
        end
    end
    local list = {}
    if not clear then return list end
    local first, wood
    for n = 1, SAMPLES do -- once round, starting and ending on a clear sample
        local i = (clear + n) % SAMPLES
        if blocked[i] then
            if not first then first, wood = n, true end
            wood = wood and not other[i]
        elseif first then
            local len = (n - first + 1) * Jump.STEP
            list[#list + 1] = { from = ((clear + first - 1) % SAMPLES) * Jump.STEP, len = len,
                wood = wood and len <= Jump.MAX_ARC }
            first = nil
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
