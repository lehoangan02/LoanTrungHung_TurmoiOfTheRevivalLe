-- The map of Thăng Long, 1592: what is where, what stops the horse, and the way through for soldiers.
-- Positions are in units of 70 pixels, west to east 0 to 37 and south to north 0 to 9. An's drawing gave the order of
-- the places; the layout below is worked out for the ring (38 pixels) and the screen (240, or 3.4 units).
-- Every x, y is where a thing touches the ground.
local Map = {}

Map.UNIT = 70 -- game pixels per unit
Map.EDGE = 40 -- how far past the dry ground the horse can go: over the mud bank and into the shallow water
Map.MUD = 26 -- how much of that is mud

local U = Map.UNIT
function Map.at(ux, uy)
    return (ux + 0.9) * U, (8.9 - uy) * U
end

Map.width, Map.height = 40.6 * U, 9.6 * U -- the last screen shows the river
-- Names for the places, with the middle of each, as in Documents/Design/thang-long.md
Map.places = { { "The breach", 2.4 }, { "The kegs", 7.7 }, { "The pots", 12.6 }, { "The stone road", 15.65 },
    { "The crossed stakes", 20.2 }, { "The fort", 30.9 } }
Map.gate = Map.at(0.65, 0) -- the horse cannot go back through the rubble
Map.start = { Map.at(1.55, 4.1) }
Map.exit = { Map.at(36.9, 4.1) }

-- The cleared ground round the fort
local glacisLeft, glacisTop = Map.at(25.2, 8.58)
local glacisRight, glacisBottom = Map.at(37.2, -0.38)
Map.glacis = { x = glacisLeft, y = glacisTop, w = glacisRight - glacisLeft, h = glacisBottom - glacisTop }

-- The north and south edges of the dry field at x. They narrow to the dike lane before the fort.
local fieldEnd, laneStart = Map.at(23.3, 0), Map.at(24.2, 0)
local _, fieldTop = Map.at(0, 6.82)
local _, fieldBottom = Map.at(0, 1.38)
local _, laneTop = Map.at(0, 6.05)
local _, laneBottom = Map.at(0, 2.0)
function Map.banks(x)
    local t = math.max(0, math.min(1, (x - fieldEnd) / (laneStart - fieldEnd)))
    local wave = 1 - t
    return fieldTop + (laneTop - fieldTop) * t + (math.sin(x / 128) * 9 + math.sin(x / 53 + 1) * 4) * wave,
        fieldBottom + (laneBottom - fieldBottom) * t + (math.sin(x / 141 + 2) * 9 + math.sin(x / 59) * 4) * wave
end

-- Whether a point is on dry ground, or no more than `extra` pixels outside it
function Map.dry(x, y, extra)
    extra = extra or 0
    if x < Map.gate then return false end
    local g = Map.glacis
    if x > g.x - extra and x < g.x + g.w + extra and y > g.y - extra and y < g.y + g.h + extra then return true end
    if x > g.x then return false end
    local top, bottom = Map.banks(x)
    return y > top - extra and y < bottom + extra
end

Map.solids = {} -- rectangles nothing can pass, each with a kind
Map.breakables = {} -- crates, kegs and pots. Only crates stop the horse; all of them stop shots

local function solid(kind, left, bottom, right, top)
    local x, y = Map.at(left, top)
    local x2, y2 = Map.at(right, bottom)
    table.insert(Map.solids, { kind = kind, x = x, y = y, w = x2 - x, h = y2 - y })
end

-- A fence is drawn as stakes this far to each side of its line (see Art.lua)
local FENCE = 7 / U

-- A thing of a fixed size in pixels round its middle
local function thing(list, kind, ux, uy, w, h)
    local x, y = Map.at(ux, uy)
    table.insert(list, { kind = kind, x = x - w / 2, y = y - h / 2, w = w, h = h })
end

-- The worn track the Mạc fled along. It runs through every gap, so the player can always see the way on.
Map.track = { { 0.6, 4.1 }, { 2.2, 4.2 }, { 3.3, 4.9 }, { 4.1, 5.25 }, { 5.0, 5.0 }, { 6.25, 4.1 }, { 7.4, 3.6 },
    { 8.5, 2.5 }, { 9.4, 2.45 }, { 10.3, 3.2 }, { 11.35, 3.6 }, { 12.6, 4.1 }, { 13.85, 4.65 }, { 15.65, 4.3 },
    { 17.0, 4.1 }, { 18.8, 4.1 }, { 19.8, 5.15 }, { 20.9, 4.9 }, { 22.0, 4.1 }, { 24.0, 4.1 }, { 26.4, 4.1 } }

-- Fences across the field. Each has one gap. Its outer ends stop on the dry ground, and a thicket fills the bank from
-- there to the water, so nobody can slip round. The gaps sit high and low in turn, so the way on is never a straight line.
Map.fences = {}
local SHORT = 12 -- pixels between the end of a fence and the bank
local function fence(kind, ux, gapSouth, gapNorth)
    local top, bottom = Map.banks((Map.at(ux, 0)))
    local north, south = 8.9 - (top + SHORT) / U, 8.9 - (bottom - SHORT) / U
    solid(kind, ux - FENCE, south, ux + FENCE, gapSouth)
    if gapNorth then solid(kind, ux - FENCE, gapNorth, ux + FENCE, north) end
    table.insert(Map.fences, { ux, north = gapNorth ~= nil, kind = kind })
    -- A wooden fence can be jumped. `fence` marks what belongs to it, for when it is barred behind him.
    if kind == "wood" then
        for i = #Map.solids - (gapNorth and 1 or 0), #Map.solids do
            Map.solids[i].soft, Map.solids[i].fence = true, (Map.at(ux, 0))
        end
    end
end
fence("wood", 4.1, 4.2) -- F1: go round its north end
fence("wood", 6.25, 3.4, 4.85) -- F2: the middle
solid("wood", 8.92 - FENCE, 3.1, 8.92 + FENCE, 5.1) -- stands alone; go round either end
Map.solids[#Map.solids].soft = true
fence("wood", 11.35, 2.85, 4.35) -- F3: low
fence("iron", 13.85, 3.9, 5.4) -- F4: high
fence("wood", 17.0, 3.35, 4.85) -- F5: the middle

-- Four kegs or four pots together, each a thing of its own that knows its set and the set's middle. Each set has a clear
-- circle round it, off the track.
Map.sets = 0
function Map.set(list, kind, x, y, set)
    for i = 0, 3 do
        table.insert(list, { kind = kind, x = x - 13 + (i % 2) * 13, y = y - 13 + math.floor(i / 2) * 13, w = 13, h = 13,
            set = set, cx = x, cy = y })
    end
end
for _, one in ipairs({ { "kegs", { { 5.2, 2.35 }, { 7.45, 5.55 }, { 7.3, 2.3 }, { 10.25, 5.2 }, { 10.35, 2.1 },
    { 29.3, 5.1 }, { 32.5, 3.1 } } }, { "pots", { { 12.45, 5.65 }, { 12.75, 2.45 }, { 14.5, 2.5 }, { 16.25, 5.85 },
    { 29.3, 3.1 }, { 32.5, 5.1 } } } }) do
    for _, at in ipairs(one[2]) do
        local x, y = Map.at(at[1], at[2])
        Map.sets = Map.sets + 1
        Map.set(Map.breakables, one[1], x, y, Map.sets)
    end
end

-- Cự mã: two wings that open towards the horse, a pair in the middle to ride round, and two behind
for _, at in ipairs({ { 18.0, 5.7 }, { 18.45, 5.2 }, { 18.45, 3.0 }, { 18.0, 2.5 }, { 19.8, 4.4 }, { 19.8, 3.85 },
    { 21.1, 5.75 }, { 21.1, 2.45 } }) do
    thing(Map.solids, "cuma", at[1], at[2], 28, 10)
end

-- Plants and rocks grow in clumps along the banks, away from the fences, and the clumps change from place to place.
-- Boulders and bamboo stop the horse and shots. He rides through bushes and reeds and over small rocks.
Map.plants = {}
local function plant(kind, x, y, size)
    if kind == "boulder" then
        table.insert(Map.solids, { kind = kind, x = x - 16, y = y - 5, w = 32, h = 10 })
    elseif kind == "bamboo" then
        table.insert(Map.solids, { kind = kind, x = x - 8, y = y - 4, w = 16, h = 8 })
    else
        table.insert(Map.plants, { kind = kind, x = x, y = y, size = size or 1 })
    end
end
-- Along a bank: how far in from the edge of the dry ground, in pixels. Below 0 is on the mud.
local function along(north, list)
    for _, at in ipairs(list) do
        local x = Map.at(at[2], 0)
        local top, bottom = Map.banks(x)
        plant(at[1], x, north and top + at[3] or bottom - at[3])
    end
end
along(true, {
    { "bamboo", 1.75, 2 }, { "bamboo", 2.1, 12 }, { "bush", 2.5, 4 }, { "rock", 2.85, 14 }, -- a grove by the breach
    { "bush", 5.0, -6 }, { "bush", 5.35, 4 },
    { "boulder", 8.5, 2 }, { "rock", 8.9, 10 }, { "bamboo", 9.25, 0 }, { "bush", 9.6, 10 }, -- behind the lone fence
    { "bush", 12.6, -8 }, { "rock", 12.95, -4 },
    { "rock", 14.5, 4 }, { "bush", 14.85, -6 },
    { "boulder", 17.95, -2 }, { "rock", 18.35, 6 },
    { "bush", 20.3, -8 }, { "bush", 20.65, 2 },
    { "bamboo", 22.5, 0 }, { "bush", 22.85, 8 }, { "boulder", 23.25, -4 },
})
along(false, {
    { "boulder", 2.0, 8 }, { "bush", 2.4, 2 }, { "bush", 2.75, 12 }, { "rock", 3.1, 0 },
    { "rock", 5.6, -6 },
    { "bush", 7.95, -4 }, { "bush", 8.3, 6 },
    { "bamboo", 9.05, 0 }, { "bamboo", 9.4, 8 }, { "bush", 9.75, -4 },
    { "boulder", 11.95, -4 }, { "bush", 12.35, -8 },
    { "bush", 14.6, -6 },
    { "bamboo", 18.7, -2 }, { "bush", 19.05, 6 }, { "rock", 19.4, -4 },
    { "bush", 21.6, -4 }, { "boulder", 22.1, -2 }, { "bamboo", 22.55, 2 }, { "bush", 22.9, -6 },
})
-- Cover out on the field
for _, at in ipairs({ { "bush", 9.42, 4.5 }, { "bush", 7.0, 4.95 }, { "rock", 3.2, 3.0 }, { "rock", 10.1, 4.3 },
    { "bush", 16.5, 2.5 }, { "rock", 20.6, 3.3 } }) do
    plant(at[1], Map.at(at[2], at[3]))
end

-- The thicket at the end of each fence: a solid block, drawn as bamboo with bushes round its foot
for _, at in ipairs(Map.fences) do
    local x = Map.at(at[1], 0)
    local top, bottom = Map.banks(x)
    for _, side in ipairs(at.north and { 1, -1 } or { -1 }) do
        local edge = side > 0 and top or bottom
        local from, to = edge + side * (SHORT - 3), edge - side * (Map.EDGE + 8)
        local wooden = at.kind == "wood"
        local thicket = { kind = "thicket", x = x - 13, y = math.min(from, to), w = 26, h = math.abs(from - to),
            soft = wooden, fence = wooden and x or nil }
        table.insert(Map.solids, thicket)
        for _, one in ipairs({ { "bamboo", -7, -3 }, { "bamboo", 9, -11 }, { "bamboo", -9, -21 }, { "bush", -19, -7, 1 },
            { "bush", 21, -5, 0.8 }, { "bush", 18, -19, 1.1 }, { "bush", 3, -23, 0.9 }, { "reeds", -20, -31 },
            { "reeds", 8, -34 } }) do
            plant(one[1], x + one[2], edge + side * one[3], one[4])
            if wooden and one[1] == "bamboo" then -- as soft as the thicket it grows from
                Map.solids[#Map.solids].soft, Map.solids[#Map.solids].fence = true, x
            end
        end
    end
end

-- Raised earth dikes between the paddies. They meet the bank where there is no fence: x, width, and which side
Map.dikes = { { 3.35, 12, 1 }, { 7.6, 12, 1 }, { 10.55, 12, 1 }, { 19.2, 12, 1 }, { 21.6, 12, 1 },
    { 1.4, 12, -1 }, { 4.95, 12, -1 }, { 10.4, 12, -1 }, { 13.2, 12, -1 }, { 18.2, 12, -1 }, { 20.7, 12, -1 },
    { 15.65, 60, 1 }, { 15.65, 60, -1 } } -- the last two carry the stone road

-- Bushes and reeds fill the rest of both banks in uneven drifts. They stop nothing, so a lap still fits there.
do
    local random = love.math.newRandomGenerator(1592)
    local function clear(kind, x, y, side)
        for _, d in ipairs(Map.dikes) do
            if d[3] == side and math.abs(Map.at(d[1], 0) - x) < d[2] / 2 + (d[2] > 30 and 36 or 17) then return false end
        end
        for _, list in ipairs({ Map.plants, Map.solids }) do
            for _, p in ipairs(list) do
                local px = p.x + (p.w or 0) / 2
                local deep = math.max(p.y - y, y - p.y - (p.h or 0))
                if p.kind == "thicket" then
                    if math.abs(px - x) < 24 then return false end
                elseif p.kind == "wood" or p.kind == "iron" then
                    if math.abs(px - x) < 30 and deep < 11 then return false end
                elseif p.kind ~= "wall" and math.abs(px - x) < 13 and deep < 6 then
                    return false
                end
            end
        end
        return true
    end
    -- From the water's edge inwards: reeds in the shallows, bushes on the mud, then fewer bushes and tufts on the grass
    local ROWS = { { "reeds", 33, 3, 9, 0.95 }, { "bush", 22, 3, 18, 1 }, { "bush", 11, 4, 20, 0.95 },
        { "bush", 0, 4, 26, 0.65 }, { "reeds", -7, 4, 30, 0.6 } }
    for _, side in ipairs({ 1, -1 }) do
        for _, row in ipairs(ROWS) do
            local kind, out, wander, step, chance = unpack(row)
            local x = Map.gate + 16
            while x < Map.at(24.5, 0) do
                local top, bottom = Map.banks(x)
                local off = out + (random:random() - 0.5) * 2 * wander
                local y = side > 0 and top - off or bottom + off
                -- Thin and thick stretches, different on each side
                local drift = 0.9 + 0.25 * math.sin(x / 47 + side * 2)
                if random:random() < chance * drift and clear(kind, x, y, side) then
                    plant(kind, x, y, 0.7 + random:random() * 0.5)
                end
                x = x + step * (0.8 + random:random() * 0.4)
            end
        end
    end
end

-- Iron caltrops, which slow the horse and hurt men's feet but do not stop anyone
Map.caltrops = {}
Map.patches = {} -- the middle of each scatter
local PATCH = 27
for _, middle in ipairs({ { 19.35, 6.05 }, { 21.0, 4.0 }, { 19.35, 2.15 } }) do
    local x, y = Map.at(middle[1], middle[2])
    table.insert(Map.patches, { x = x, y = y })
    for i = 0, 8 do
        table.insert(Map.caltrops, { x = x + (i * 17) % 44 - 22, y = y + (i * 29) % 40 - 20 })
    end
end

-- The scatter of caltrops a point is in, if any
function Map.patchAt(x, y)
    for _, patch in ipairs(Map.patches) do
        if (x - patch.x) ^ 2 + (y - patch.y) ^ 2 < PATCH ^ 2 then return patch end
    end
end

-- The stacks of crates at the east end of the field, thicker towards the banks, with a way 90 px wide between them: a
-- whole ring is 76 across
for _, side in ipairs({ -1, 1 }) do
    for row = 0, 5 do
        for column = 0, row >= 3 and 2 or 1 do
            local x, y = Map.at(22.9, 4.1)
            table.insert(Map.breakables, { kind = "crate", x = x - 16 * (column + 1), y = y + side * (53 + 16 * row) - 8,
                w = 16, h = 16 })
        end
    end
end

-- The fort: four walls with a gate in the west and one in the east
local W, E, S, N = 26.4, 35.55, 0.67, 7.54
Map.fort = { left = W, right = E, bottom = S, top = N, wall = 0.52 }
solid("wall", W, N - 0.52, E, N)
solid("wall", W, S, E, S + 0.52)
solid("wall", W, 5.25, W + 0.52, N)
solid("wall", W, S, W + 0.52, 2.95)
solid("wall", E - 0.52, 5.1, E, N)
solid("wall", E - 0.52, S, E, 3.1)
-- The doors, which open and shut during the game, so the level adds them to its own breakables
Map.doors = {}
for side, at in pairs({ west = { W + 0.52, 2.95, 5.25 }, east = { E - 0.52 + 12 / U, 3.1, 5.1 } }) do
    local right, top = Map.at(at[1], at[3])
    local _, bottom = Map.at(0, at[2])
    Map.doors[side] = { x = right - 12, y = top, w = 12, h = bottom - top }
end
for _, at in ipairs({ { 29.95, 5.8 }, { 32.35, 5.8 }, { 29.95, 2.4 }, { 32.35, 2.4 } }) do
    thing(Map.solids, "barricade", at[1], at[2], 54, 9)
end

-- The sections, each held by its own rear guard: where it starts, and the gap in the fence there. Crossed stakes bar the
-- gap once the horse is through. The first has no bar, since there is only the quiet breach behind it.
Map.sections = { { 4.1 }, { 6.25, 3.4, 4.85 }, { 11.35, 2.85, 4.35 }, { 13.85, 3.9, 5.4 }, { 17.0, 3.35, 4.85 },
    { W + 0.52, 2.95, 5.25 } }
for number, section in ipairs(Map.sections) do
    local south, north = section[2] or 4.6, section[3] or 5.6
    section.west = Map.at(section[1], 0)
    section.entry = { Map.at(section[1] + 0.5, (south + north) / 2) }
    if number > 1 and number < #Map.sections then
        local _, top = Map.at(0, north)
        local _, bottom = Map.at(0, south)
        section.bar = { x = section.west - 10, y = top, w = 20, h = bottom - top }
    end
end

function Map.newBreakables()
    local list = {}
    for i, r in ipairs(Map.breakables) do
        -- A copy, since a keg's fuse is kept on it
        list[i] = { kind = r.kind, x = r.x, y = r.y, w = r.w, h = r.h, set = r.set, cx = r.cx, cy = r.cy }
    end
    return list
end

-- The rectangle within `margin` of a point, if there is one
function Map.hit(rects, x, y, margin)
    for _, r in ipairs(rects) do
        if x > r.x - margin and x < r.x + r.w + margin and y > r.y - margin and y < r.y + r.h + margin then
            return r
        end
    end
end

-- Every solid's rectangle is the drawn base of its picture (Tests/Cases/thanglongjumphigh.lua measures the drawing), and
-- the horse's middle stops this far outside it: at its sides, and in front of and behind it
local LONG, DEEP = 3, 3
Map.LONG, Map.DEEP = LONG, DEEP
local function blocks(r, x, y)
    return x > r.x - LONG and x < r.x + r.w + LONG and y > r.y - DEEP and y < r.y + r.h + DEEP
end
Map.blocks = blocks

-- What stops the horse but can be jumped at the cost of two jumps (see Jump.lua)
Map.HIGH = { cuma = true, boulder = true, crate = true, barricade = true }

-- How far a point is from the ground where `r` stops the horse, 0 inside it
function Map.clearance(r, x, y)
    local dx = math.max(r.x - LONG - x, x - r.x - r.w - LONG, 0)
    local dy = math.max(r.y - DEEP - y, y - r.y - r.h - DEEP, 0)
    return math.sqrt(dx * dx + dy * dy)
end
-- `solids`: only these fixed things, when the caller has already picked out those that matter
function Map.canRide(x, y, breakables, solids)
    if not Map.dry(x, y, Map.EDGE) or x >= Map.width - 6 then return false end
    for _, r in ipairs(solids or Map.solids) do
        if blocks(r, x, y) then return false end
    end
    for _, r in ipairs(breakables) do
        if (r.kind == "crate" or r.kind == "door" or r.kind == "bar") and blocks(r, x, y) then return false end
    end
    return true
end

-- Whether the horse would run onto the iron spikes there
function Map.spiked(x, y)
    for _, r in ipairs(Map.solids) do
        if r.kind == "iron" and blocks(r, x, y) then return true end
    end
    return false
end

-- The share of ring positions from x1 to x2, in units, where a whole lap fits. The level is about closing
-- circles, so Tests/Cases/thanglong.lua fails if a change to the map leaves too little.
function Map.lapRoom(ux1, ux2, radius)
    local from, to = Map.at(ux1, 0), Map.at(ux2, 0)
    local fits, total = 0, 0
    for cx = from, to, 8 do
        for cy = 0, Map.height, 8 do
            if Map.dry(cx, cy) and not Map.hit(Map.solids, cx, cy, 0) then
                total = total + 1
                local clear = true
                for i = 0, 47 do
                    local a = i * math.pi / 24
                    if not Map.canRide(cx + math.cos(a) * radius, cy + math.sin(a) * radius, Map.breakables) then
                        clear = false
                        break
                    end
                end
                if clear then fits = fits + 1 end
            end
        end
    end
    return fits / total
end

-- Soldiers keep to dry ground
function Map.canStand(x, y)
    return Map.dry(x, y, -4) and not Map.hit(Map.solids, x, y, 6) and not Map.hit(Map.breakables, x, y, 6)
end

-- The way to one place from everywhere: each open cell holds its distance in cells. It is slow to work out, so
-- the level asks for every way while it loads, and it is kept for the next try. With `limit`, only the cells that near are
-- worked out, which is quick, and nothing is kept.
local CELL = 10
local COLUMNS, ROWS = math.ceil(Map.width / CELL), math.ceil(Map.height / CELL)
local open
local ways = {}
function Map.wayTo(x, y, limit)
    if not open then
        open = {}
        for c = 0, COLUMNS - 1 do
            for r = 0, ROWS - 1 do open[c * ROWS + r] = Map.canStand((c + 0.5) * CELL, (r + 0.5) * CELL) end
        end
    end
    local first = math.floor(x / CELL) * ROWS + math.floor(y / CELL)
    if ways[first] and not limit then return ways[first] end
    local way, queue, head = { [first] = 0 }, { first }, 1
    while queue[head] do
        local cell = queue[head]
        head = head + 1
        local r = cell % ROWS
        for _, step in ipairs({ ROWS, -ROWS, r < ROWS - 1 and 1 or 0, r > 0 and -1 or 0 }) do
            local to = cell + step
            if open[to] and not way[to] and way[cell] < (limit or math.huge) then
                way[to] = way[cell] + 1
                table.insert(queue, to)
            end
        end
    end
    if not limit then ways[first] = way end
    return way
end

-- The next point to walk to on a way, or nil when already there or lost
function Map.nextStep(way, x, y)
    local column, row = math.floor(x / CELL), math.floor(y / CELL)
    local here = way[column * ROWS + row]
    local best, bx, by = here or math.huge, nil, nil
    for dc = -1, 1 do
        for dr = -1, 1 do
            local c, r = column + dc, row + dr
            local far = r >= 0 and r < ROWS and way[c * ROWS + r]
            -- No cutting corners
            local clear = dc == 0 or dr == 0 or (way[column * ROWS + r] and way[c * ROWS + row])
            if far and clear and far < best then
                best, bx, by = far, (c + 0.5) * CELL, (r + 0.5) * CELL
            end
        end
    end
    return bx, by
end

return Map
