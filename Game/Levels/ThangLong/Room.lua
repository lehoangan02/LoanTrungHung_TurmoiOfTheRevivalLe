-- How much room a man has. The ring bends away from a hard boundary (or stops at it), so a man close against one, or
-- in a corner, cannot be caught. Men keep out of those places (see Men.lua). Plain distances to the hard things, since
-- building rings for sixty men would be far too slow; Tests/Cases/thanglongroom.lua checks them against real rings.
local Map = require("Game.Levels.ThangLong.Map")

local Room = {}

-- How far from a side of a hard thing a man must be, and from its top or bottom (the horse is longer than it is deep)
local SIDE, FRONT = 15, 9
local ROUND = 14 -- in an inner corner the ring cuts it off: the radius of what it cannot reach
local MOST = 24 -- more room than this is all the same
local BESIDE = 6 -- soldiers cannot stand nearer than this, so within it a man is beside the thing and not past it
local BUCKET = 64
-- Places no ring can reach that the distances below do not show: between the stakes and a barred fence, and among the
-- crates. Found with real rings by Tests/Cases/thanglongroom.lua, which lists new ones after a change to the map.
local POCKETS = {
    { 368, 503, 377, 515 }, { 876, 515, 891, 531 }, { 917, 527, 921, 531 }, { 1007, 506, 1011, 510 },
    { 1272, 150, 1280, 250 }, { 1272, 424, 1280, 507 }, { 1588, 203, 1602, 246 }, { 1588, 430, 1612, 486 },
    { 1596, 481, 1668, 531 }, { 1607, 416, 1611, 420 }, { 1625, 317, 1677, 354 }, { 1652, 176, 1674, 195 },
}
local buckets, list, count, changes

-- Every hard thing as a rectangle. `east`: it only counts for a man east of this x, which is the side the horse is on
-- once the fence is barred (and the fort's side of its gates).
local function build(breakables)
    buckets = {}
    local function add(x0, y0, x1, y1, east)
        local r = { x0, y0, x1, y1, east }
        for i = math.floor((x0 - SIDE - MOST) / BUCKET), math.floor((x1 + SIDE + MOST) / BUCKET) do
            buckets[i] = buckets[i] or {}
            table.insert(buckets[i], r)
        end
    end
    local barred, gaps = {}, {}
    for number, section in ipairs(Map.sections) do
        if section.bar then barred[section.west], gaps[number] = true, section.bar end
    end
    for _, r in ipairs(Map.solids) do
        -- Small things (stakes, boulders, a bamboo clump) a ring simply goes round
        if r.kind == "wall" or r.kind == "iron" or r.kind == "barricade" or r.kind == "thicket" and not r.soft then
            add(r.x, r.y, r.x + r.w, r.y + r.h)
        elseif r.fence and barred[r.fence] then -- a fence with stakes in its gap, with its thickets
            add(r.x, r.y, r.x + r.w, r.y + r.h, r.fence)
        end
    end
    for _, bar in pairs(gaps) do add(bar.x, bar.y, bar.x + bar.w, bar.y + bar.h, bar.x + bar.w / 2) end
    local west, east = Map.doors.west, Map.doors.east
    add(west.x, west.y, west.x + west.w, west.y + west.h, west.x) -- only from inside
    add(east.x, east.y, east.x + east.w, east.y + east.h)
    for _, r in ipairs(breakables) do
        if r.kind == "crate" then add(r.x, r.y, r.x + r.w, r.y + r.h) end
    end
    -- The rubble at the west end: the horse stops at the line itself
    add(-1000, -1000, Map.gate - SIDE + 6, Map.height + 1000)
end

-- The room at a point: below 0 no ring can catch a man there. `breakables` and `changed` are the level's, so that
-- broken crates are forgotten.
function Room.at(x, y, breakables, changed)
    if breakables ~= list or #breakables ~= count or changed ~= changes then
        list, count, changes = breakables, #breakables, changed
        build(breakables)
    end
    local sx, sy = MOST, MOST
    for _, r in ipairs(buckets[math.floor(x / BUCKET)] or {}) do
        if not r[5] or x > r[5] then
            local gx, gy = math.max(r[1] - x, x - r[3]), math.max(r[2] - y, y - r[4])
            if gy < BESIDE then
                if gx - SIDE < sx then sx = gx - SIDE end
            elseif gx < BESIDE then
                if gy - FRONT < sy then sy = gy - FRONT end
            end
        end
    end
    local room = sx < ROUND and sy < ROUND and ROUND - math.sqrt((ROUND - sx) ^ 2 + (ROUND - sy) ^ 2) or math.min(sx, sy)
    for _, p in ipairs(POCKETS) do
        local gx, gy = math.max(p[1] - x, x - p[3]), math.max(p[2] - y, y - p[4])
        local off = gx > 0 and gy > 0 and math.sqrt(gx * gx + gy * gy) or math.max(gx, gy)
        if off < room then room = off end
    end
    return room
end

return Room
