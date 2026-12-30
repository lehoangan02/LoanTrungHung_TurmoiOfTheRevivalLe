-- The path the horse rides round the middle of the ring. It is a circle, except where the circle would go past a hard
-- boundary (water, the ends of the map, the fort's walls and gates, a fence barred behind him) or would only brush
-- something (see Level:hard). There it bends inwards:
-- it leaves the circle early, runs along the boundary and joins the circle again, with no corner. It is described as a
-- radius for each angle (the level's `aim`), so the crank still turns him one angle at a time.
--
-- How a bend is made: for each angle, the furthest legal radius. Each angle then takes the least of those within
-- 2 * HALF of it, and the result is averaged twice over HALF to either side. That is smooth, and never goes past the
-- legal radius. Where less than LEAST is legal the path stays at LEAST, which runs into the boundary: the ring is crossed
-- out there and the horse stops.
local Map = require("Game.Levels.ThangLong.Map")

local Ring = {}

Ring.RADIUS = 38
Ring.LEAST = 19 -- half: any tighter and it is no circle
local SAMPLES = 126
local STEP = 2 * math.pi / SAMPLES
local HALF = 7 -- samples, about a third of a radian
local SPARE = 1 -- a bent path keeps this far inside, or a corner could poke between two spokes
local PROBE = 9.5 -- how far apart the first looks along a spoke are; every hard thing is thicker

local COS, SIN = {}, {}
for i = 0, SAMPLES - 1 do COS[i], SIN[i] = math.cos(i * STEP), math.sin(i * STEP) end

-- The radius at an angle. path: nil for the whole circle.
function Ring.at(path, a)
    if not path then return Ring.RADIUS end
    local at = (a / STEP) % SAMPLES
    local i = math.floor(at)
    local from, to = path[i % SAMPLES], path[(i + 1) % SAMPLES]
    return from + (to - from) * (at - i)
end

-- Where the horse is at an angle
function Ring.point(cx, cy, path, a)
    local r = Ring.at(path, a)
    return cx - math.cos(a) * r, cy - math.sin(a) * r
end

local function average(list)
    local out, sum = {}, 0
    for i = -HALF, HALF do sum = sum + list[i % SAMPLES] end
    for i = 0, SAMPLES - 1 do
        out[i] = sum / (2 * HALF + 1)
        sum = sum + list[(i + HALF + 1) % SAMPLES] - list[(i - HALF) % SAMPLES]
    end
    return out
end

-- Whether nothing hard can be near enough to bend a ring round (cx, cy)
local function open(cx, cy, solids, breakables)
    return #solids == 0 and #breakables == 0 and cx - Ring.RADIUS >= Map.gate and cx + Ring.RADIUS < Map.width - 6
        and Map.dry(cx, cy, -1)
end

-- The furthest legal radius along spoke i, and whether that is less than the full one
local function spoke(cx, cy, solids, breakables, i)
    local full, canRide = Ring.RADIUS, Map.canRide
    local dx, dy = -COS[i], -SIN[i]
    local clear, r = nil, Ring.LEAST
    while true do
        if not canRide(cx + dx * r, cy + dy * r, breakables, solids) then break end
        clear = r
        if r >= full then return full, false end
        r = math.min(full, r + PROBE)
    end
    if not clear then return Ring.LEAST, true end
    local low, high = clear, r
    for _ = 1, 7 do
        local middle = (low + high) / 2
        if canRide(cx + dx * middle, cy + dy * middle, breakables, solids) then low = middle else high = middle end
    end
    return math.max(Ring.LEAST, low - SPARE), true
end

-- The path round (cx, cy), or nil where it is the whole circle. solids and breakables: the hard things near it.
function Ring.path(cx, cy, solids, breakables)
    if open(cx, cy, solids, breakables) then return nil end
    local legal, bent = {}, false
    for i = 0, SAMPLES - 1 do
        local r, short = spoke(cx, cy, solids, breakables, i)
        legal[i], bent = r, bent or short
    end
    if not bent then return nil end
    local least = {}
    for i = 0, SAMPLES - 1 do
        local low = legal[i]
        for k = -2 * HALF, 2 * HALF do
            local other = legal[(i + k) % SAMPLES]
            if other < low then low = other end
        end
        least[i] = low
    end
    return average(average(least))
end

-- Ring.at(Ring.path(...), a), looking only at the spokes that bear on that one angle: about half the work, for the
-- search that fits a ring to the horse
function Ring.radius(cx, cy, solids, breakables, a)
    if open(cx, cy, solids, breakables) then return Ring.RADIUS end
    local at = (a / STEP) % SAMPLES
    local first = math.floor(at)
    local legal = {}
    for k = -4 * HALF, 4 * HALF + 1 do
        legal[k] = spoke(cx, cy, solids, breakables, (first + k) % SAMPLES)
    end
    local one, two = 0, 0
    for j = -2 * HALF, 2 * HALF + 1 do
        local low = legal[j]
        for k = j - 2 * HALF, j + 2 * HALF do
            if legal[k] < low then low = legal[k] end
        end
        -- Two averages over HALF to either side weigh the samples as a triangle
        local weight = 2 * HALF + 1 - math.abs(j)
        if weight > 0 then one = one + weight * low end
        weight = 2 * HALF + 1 - math.abs(j - 1)
        if weight > 0 then two = two + weight * low end
    end
    local whole = (2 * HALF + 1) ^ 2
    return (one + (two - one) * (at - first)) / whole
end

local PIN = 0.9 -- radians to either side over which a path is drawn in to meet the horse

-- The path drawn in, smoothly, so that its radius at angle `a` is no more than rho. Only ever inwards, so it stays
-- legal. This is for where the boundary turns so sharply that no ring has the horse on it exactly.
function Ring.pin(path, a, rho)
    local drop = Ring.at(path, a) - rho
    if drop < 0.01 then return path end
    local pinned = {}
    for i = 0, SAMPLES - 1 do
        local far = math.abs((i * STEP - a + math.pi) % (2 * math.pi) - math.pi)
        local share = far < PIN and math.cos(far / PIN * math.pi / 2) ^ 2 or 0
        pinned[i] = math.max(Ring.LEAST, (path and path[i] or Ring.RADIUS) - drop * share)
    end
    return pinned
end

-- How far apart two rings are, at the angle where they are furthest apart
function Ring.apart(x1, y1, path1, x2, y2, path2)
    local most = 0
    for i = 0, SAMPLES - 1, 3 do
        local more = Ring.at(path2, i * STEP) - Ring.at(path1, i * STEP)
        local dx, dy = x2 - x1 - COS[i] * more, y2 - y1 - SIN[i] * more
        most = math.max(most, dx * dx + dy * dy)
    end
    return math.sqrt(most)
end

-- The ring `share` of the way (0 to 1) from one to another, for drawing: its middle and path
function Ring.between(x1, y1, path1, x2, y2, path2, share)
    local path = {}
    for i = 0, SAMPLES - 1 do
        local from = path1 and path1[i] or Ring.RADIUS
        path[i] = from + ((path2 and path2[i] or Ring.RADIUS) - from) * share
    end
    return x1 + (x2 - x1) * share, y1 + (y2 - y1) * share, path
end

-- Whether a ring round (cx, cy) has room inside the map's edges: its middle not so far out in the water (or past an
-- end of the map) that even the tightest bend would be in deep water
function Ring.inMap(cx, cy)
    return Map.dry(cx, cy, Map.EDGE - Ring.LEAST)
end

return Ring
