-- Draws the map of Thăng Long, 1592, its soldiers and Hoàng Đình Ái. Plain shapes until the finished art.
local Kit = require("Game.Levels.Kit")
local Map = require("Game.Levels.ThangLong.Map")

local Art = {}

-- Seen from above under a gray sky: flat colors, one lighter and one darker band each
local WATER, RIPPLE, SHALLOW = 0x3f5f60, 0x5d7f7c, 0x6b8580
local MUD, MUD_LIP = 0x9c7f52, 0x6f5838
local GROUND, TUFT, EARTH = 0xb0a070, 0x7d7440, 0xc9b58c
local GRASS, TRACK, TRACK_EDGE = 0xa09661, 0xc4b083, 0xb5a274
local RICE = 0x8fa65c
local STONE, STONE_LINE = 0x8b8c86, 0x6d6e6a

local function box(x, y, w, h, fill, line)
    Kit.set(line or 0x000000)
    love.graphics.rectangle("fill", x, y, w, h)
    Kit.set(fill)
    love.graphics.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
end

-- The strip between the banks, `extra` pixels wider on each side
local function strip(from, to, extra)
    local STEP = 12
    for x = from - from % STEP, to, STEP do
        local t1, b1 = Map.banks(x)
        local t2, b2 = Map.banks(x + STEP)
        love.graphics.polygon("fill", x, t1 - extra, x + STEP, t2 - extra, x + STEP, b2 + extra, x, b1 + extra)
    end
end

local function round(r, extra, radius)
    love.graphics.rectangle("fill", r.x - extra, r.y - extra, r.w + 2 * extra, r.h + 2 * extra, radius, radius)
end

-- One dike, from the edge of the map to the dry ground above (1) or below (-1) the field. It spreads out like a foot
-- where it meets the bank, so the two run into each other. grow: pixels wider on each side.
local function dike(x, width, side, grow)
    local top, bottom = Map.banks(x)
    local flare, long = width > 30 and 30 or 11, width > 30 and 46 or 26
    local from = side > 0 and top - Map.MUD or bottom + Map.MUD -- the water's edge of the mud
    local function half(out) return width / 2 + grow + flare * math.max(0, 1 - math.max(0, out) / long) ^ 2 end
    local function slice(out, to)
        local a, b = half(out), half(to)
        local y1, y2 = from - side * out, from - side * to
        love.graphics.polygon("fill", x - a, y1, x + a, y1, x + b, y2, x - b, y2)
    end
    for out = -Map.MUD, long, 4 do slice(out, out + 4.5) end
    slice(long, Map.height / 2) -- straight from here on
end

local function dikes(left, right, color, grow)
    Kit.set(color)
    for _, d in ipairs(Map.dikes) do
        local x = Map.at(d[1], 0)
        if x + 70 > left and x - 70 < right then dike(x, d[2], d[3], grow) end
    end
end

-- Rows of young rice in every other paddy
local function rice(left, right)
    Kit.set(RICE)
    for _, side in ipairs({ 1, -1 }) do
        for x = left - left % 15, right, 15 do
            if x > Map.gate + 20 and x < Map.glacis.x - 80 then
                local passed, near = 0, false
                for _, d in ipairs(Map.dikes) do
                    local dx = Map.at(d[1], 0)
                    if d[3] == side then
                        if dx < x then passed = passed + 1 end
                        near = near or math.abs(dx - x) < d[2] / 2 + 9
                    end
                end
                if (passed + (side > 0 and 0 or 1)) % 2 == 0 and not near then
                    local top, bottom = Map.banks(x)
                    for row = 0, 5 do
                        local y = side > 0 and top - 58 - row * 14 or bottom + 62 + row * 14
                        if y > 4 and y < Map.height - 2 then
                            love.graphics.line(x - 3, y - 4, x, y, x + 3, y - 4)
                            love.graphics.line(x, y, x, y - 6)
                        end
                    end
                end
            end
        end
    end
end

-- The worn track: circles along the line, so the bends are round
local function track(left, right)
    for _, layer in ipairs({ { TRACK_EDGE, 25 }, { TRACK, 20 } }) do
        Kit.set(layer[1])
        for i = 1, #Map.track - 1 do
            local x1, y1 = Map.at(Map.track[i][1], Map.track[i][2])
            local x2, y2 = Map.at(Map.track[i + 1][1], Map.track[i + 1][2])
            if x2 > left - 30 and x1 < right + 30 then
                local steps = math.ceil(Kit.distance(x1, y1, x2, y2) / 6)
                for k = 0, steps do
                    local x = x1 + (x2 - x1) * k / steps
                    -- The width wanders a little, so it looks trodden and not drawn with a ruler
                    love.graphics.circle("fill", x, y1 + (y2 - y1) * k / steps, layer[2] + math.sin(x / 17) * 2, 20)
                end
            end
        end
    end
end

local function ground(left, right, top, bottom, time)
    Kit.set(WATER)
    love.graphics.rectangle("fill", left, top, right - left, bottom - top)
    Kit.set(RIPPLE)
    for row = math.floor(top / 18), math.ceil(bottom / 18) do
        for column = math.floor(left / 40) - 1, math.ceil(right / 40) do
            local x = column * 40 + (row * 23) % 40 + math.sin(time * 0.8 + row) * 2
            love.graphics.line(x, row * 18, x + 5, row * 18 - 2, x + 10, row * 18, x + 15, row * 18 - 2)
        end
    end
    rice(left, right)

    local g = Map.glacis
    local from, to = math.max(left, Map.gate - 60), math.min(right, g.x + 10)
    local function bank(color, extra)
        Kit.set(color)
        if from < to then strip(from, to, extra) end
        if right > g.x - 60 then round(g, extra, 40) end
    end
    -- All the dark edges first, then all the mud, so no line is left where a dike meets the bank
    bank(SHALLOW, Map.EDGE)
    bank(MUD_LIP, Map.MUD + 2)
    dikes(left, right, MUD_LIP, 2)
    bank(MUD, Map.MUD)
    dikes(left, right, MUD, 0)
    bank(MUD_LIP, 1)
    if right > g.x - 60 then
        Kit.set(EARTH)
        round(g, 0, 40)
    end
    if from < to then
        Kit.set(GROUND)
        strip(from, math.min(to, (Map.at(23.3, 0))), 0)
        Kit.set(EARTH)
        local bare = Map.at(23.3, 0)
        if to > bare then strip(bare, to, 0) end
        if to > bare - 30 then -- the grass gives out in a ragged edge
            local t, b = Map.banks(bare)
            for i = 0, math.floor((b - t - 20) / 14) do
                love.graphics.circle("fill", bare + 2, t + 14 + i * 14, 9 + (i * 5) % 11)
            end
        end
    end

    -- Grass in patches, thinner on the track
    for i = 0, 46 do
        local x = Map.gate + 40 + i * 33
        if x > left - 40 and x < right + 40 and x < Map.at(23, 0) then
            local t, b = Map.banks(x)
            local y = t + 34 + (i * 97) % (b - t - 68)
            Kit.set(GRASS)
            love.graphics.ellipse("fill", x, y, 24 + i % 3 * 5, 11 + i % 4 * 2)
            Kit.set(TUFT)
            for k = 0, 3 do
                local gx, gy = x - 15 + k * 10, y - 4 + (k * 7 + i) % 9
                love.graphics.line(gx - 2, gy - 3, gx, gy, gx + 2, gy - 3)
            end
        end
    end
    track(left, right)
end

-- The same number between 0 and 1 every time for the same a and b
local function chance(a, b) return (math.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1 end

-- The stone road. Its last slabs lie loose on the earth of the dikes, and dirt creeps over its sides.
local function road(left, right)
    local x1, x2 = Map.at(14.88, 0), Map.at(16.42, 0)
    if x2 + 20 < left or x1 - 20 > right then return end
    local ROW, HALF = 14, (x2 - x1) / 8
    local top, bottom = Map.banks((x1 + x2) / 2)

    -- Trodden earth under and beside it. At the ends it is the mud of the dike, reaching in over the grass.
    Kit.set(TRACK_EDGE)
    for y = top + 14, bottom - 14, 9 do
        love.graphics.circle("fill", x1 + 2, y, 7 + chance(y, 1) * 5)
        love.graphics.circle("fill", x2 - 2, y, 7 + chance(y, 2) * 5)
    end
    Kit.set(MUD)
    for x = x1 - 4, x2 + 4, 8 do
        local t, b = Map.banks(x)
        love.graphics.circle("fill", x, t + 1, 9 + chance(x, 3) * 7)
        love.graphics.circle("fill", x, b - 1, 9 + chance(x, 4) * 7)
    end

    for i = -3, math.ceil((bottom - top) / ROW) + 3 do
        local y = top + i * ROW
        local column = 0 -- four slabs, or three between two halves
        while column < 8 do
            local wide = (i % 2 == 1 and (column == 0 or column == 7)) and 1 or 2
            local x, w = x1 + column * HALF, wide * HALF
            local t, b = Map.banks(x + w / 2)
            local out = math.max(t - y - ROW / 2, y + ROW / 2 - b) -- how far past the dry ground
            local keep = out < -8 and 1 or out < 6 and 0.9 or out < 20 and 0.55 or out < 34 and 0.22 or 0
            if wide == 1 then keep = keep * 0.6 end
            if chance(i, column) < keep then
                local slip = out < -8 and 0 or 5 -- loose slabs have slipped a little
                local sx, sy = x + (chance(i, column + 20) - 0.5) * slip, y + (chance(i, column + 40) - 0.5) * slip
                Kit.set(STONE_LINE)
                love.graphics.rectangle("fill", sx, sy, w, ROW, 2, 2)
                local shade = chance(i, column + 60)
                Kit.set(shade < 0.2 and 0x82837d or shade > 0.8 and 0x969790 or STONE)
                love.graphics.rectangle("fill", sx + 0.75, sy + 0.75, w - 1.5, ROW - 1.5, 2, 2)
            end
            column = column + wide
        end
    end

    -- The track runs up onto the first slabs on both sides
    Kit.set(TRACK)
    local _, west = Map.at(0, 4.45)
    local _, east = Map.at(0, 4.19)
    for dy = -18, 18, 4 do
        local round = math.sqrt(1 - (dy / 24) ^ 2)
        for x = -14, 10, 6 do
            if x < (4 + chance(dy, 5) * 12) * round then love.graphics.circle("fill", x1 + x, west + dy, 4.5) end
            if x < (4 + chance(dy, 6) * 12) * round then love.graphics.circle("fill", x2 - x, east + dy, 4.5) end
        end
    end
end

local function fort(left)
    local f = Map.fort
    local x1, y1 = Map.at(f.left, f.top)
    local x2, y2 = Map.at(f.right, f.bottom)
    if x1 > left + 300 then return end
    -- The way out to the river
    local rx, ry = Map.at(f.right, 5.1)
    local _, ry2 = Map.at(0, 3.1)
    Kit.set(STONE)
    love.graphics.rectangle("fill", rx - 2, ry, Map.at(36.8, 0) - rx, ry2 - ry)
    -- A plank landing out over the river
    local px, py = Map.at(36.8, 4.5)
    box(px, py, 96, 56, 0x6b4a2c)
    for i = 0, 11 do box(px + i * 8, py, 9, 52, i % 3 == 0 and 0xa87c4a or 0x9a7040) end
    Kit.set(0xa9aaa2)
    love.graphics.rectangle("fill", x1, y1, x2 - x1, y2 - y1)
    -- The cobbled square in the middle
    local sx, sy = Map.at(28.82, 6.4)
    local sw, sh = 4.6 * Map.UNIT, 4.6 * Map.UNIT
    Kit.set(STONE_LINE)
    love.graphics.rectangle("fill", sx, sy, sw, sh, 10, 10)
    Kit.set(STONE)
    for c = 0, 13 do
        for r = 0, 13 do love.graphics.rectangle("fill", sx + 1 + c * 23, sy + 1 + r * 23, 21, 21) end
    end
end

-- One upright log (or iron bar) cut to a point
local function stake(x, y, iron)
    local dark, light = iron and 0x59626a or 0x6b4a2c, iron and 0xb4bcc0 or 0x9a7040
    Kit.set(0x000000)
    love.graphics.polygon("fill", x - 5, y + 7, x - 5, y - 6, x, y - 13, x + 5, y - 6, x + 5, y + 7)
    Kit.set(dark)
    love.graphics.polygon("fill", x - 4, y + 6, x - 4, y - 6, x, y - 11, x + 4, y - 6, x + 4, y + 6)
    Kit.set(light)
    love.graphics.polygon("fill", x - 4, y + 6, x - 4, y - 6, x, y - 11, x + 1, y - 6, x + 1, y + 6)
end

-- Kegs are squat with hoops and pots are round with a neck, so they differ without color too
local function keg(x, y)
    box(x - 6, y - 6, 12, 12, 0x9d4e3d)
    Kit.set(0x000000)
    love.graphics.line(x - 5, y - 2.5, x + 5, y - 2.5)
    love.graphics.line(x - 5, y + 2.5, x + 5, y + 2.5)
end
local function pot(x, y)
    Kit.set(0x000000)
    love.graphics.circle("fill", x, y + 1, 6)
    love.graphics.rectangle("fill", x - 4, y - 7, 8, 4)
    Kit.set(0x5f7d4f)
    love.graphics.circle("fill", x, y + 1, 5)
    Kit.set(0xa9b98a)
    love.graphics.rectangle("fill", x - 3, y - 6, 6, 2)
end

-- A beam with sharpened stakes crossing it
local function crossed(r)
    local x, y = r.x + r.w / 2, r.y + r.h - 9
    for _, layer in ipairs({ { 0x000000, 4.5 }, { 0x9a7040, 2.5 } }) do
        Kit.set(layer[1])
        love.graphics.setLineWidth(layer[2])
        for side = -1, 1, 2 do
            love.graphics.line(x + side * 6 - 6, y - 9, x + side * 6 + 6, y + 9)
            love.graphics.line(x + side * 6 + 6, y - 9, x + side * 6 - 6, y + 9)
        end
        love.graphics.line(x - 14, y, x + 14, y)
    end
    love.graphics.setLineWidth(1)
end

-- Two long dark stakes lashed together with rope where they cross: taller and darker than the crossed stakes of the
-- field, which can be jumped. (x, y): the middle of their feet.
local function closing(x, y)
    for _, layer in ipairs({ { 0x000000, 5.5 }, { 0x4a2f1c, 3 } }) do
        Kit.set(layer[1])
        love.graphics.setLineWidth(layer[2])
        love.graphics.line(x - 8, y - 2, x + 7, y - 32)
        love.graphics.line(x + 8, y - 2, x - 7, y - 32)
    end
    love.graphics.setLineWidth(1)
    for _, at in ipairs({ { -7, -32 }, { 7, -32 } }) do -- cut to points
        Kit.set(0x000000)
        love.graphics.polygon("fill", x + at[1] - 3, y + at[2] + 2, x + at[1] * 1.3, y + at[2] - 6, x + at[1] + 3, y + at[2] + 2)
    end
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 5, y - 21, 10, 7)
    Kit.set(0xe0cc92)
    love.graphics.rectangle("fill", x - 4, y - 20, 8, 5)
    Kit.set(0x6b4a2c)
    love.graphics.line(x - 4, y - 18.5, x + 4, y - 17.5)
end

local function pennant(x, y)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 1.5, y - 52, 3, 36)
    love.graphics.polygon("fill", x, y - 54, x + 19, y - 47, x, y - 39)
    Kit.set(0xd8392b)
    love.graphics.polygon("fill", x + 1, y - 52, x + 16, y - 47, x + 1, y - 41)
end

local function crate(r)
    -- The lid, and the front below it
    box(r.x, r.y - 10, r.w, r.h, 0xc99a55)
    box(r.x, r.y + r.h - 11, r.w, 11, 0x96692f)
    Kit.set(0x655545)
    love.graphics.line(r.x + 2, r.y + r.h - 9, r.x + r.w - 2, r.y + r.h - 2)
    love.graphics.line(r.x + r.w - 2, r.y + r.h - 9, r.x + 2, r.y + r.h - 2)
end

local function boulder(r)
    local x, y = r.x + r.w / 2, r.y + r.h - 9
    Kit.set(0x000000)
    love.graphics.polygon("fill", x - 16, y + 8, x - 11, y - 8, x + 3, y - 12, x + 15, y - 3, x + 13, y + 9)
    Kit.set(0x676a64)
    love.graphics.polygon("fill", x - 14, y + 7, x - 10, y - 7, x + 3, y - 10, x + 13, y - 2, x + 11, y + 7)
    Kit.set(0x969a92)
    love.graphics.polygon("fill", x - 10, y - 1, x - 8, y - 6, x + 3, y - 9, x + 8, y - 3, x - 1, y + 1)
end

-- A clump of tall stems from one root, bending outwards, with pointed leaves on the upper half. Three times as
-- tall as a bush. `faded`: someone is behind it, so let them show through.
local STEMS = { { -5, -17, 46 }, { 5, 18, 49 }, { -3, -8, 60 }, { 3, 9, 57 }, { 0, 1, 66 } }
local function bamboo(r, faded)
    local x, y = r.x + r.w / 2, r.y + r.h - 1
    local alpha = faded and 0.3 or 1
    Kit.set(0x000000, 0.18)
    love.graphics.ellipse("fill", x, y, 14, 4)
    -- Where a stem is at `up`, from 0 at the root to 1 at the tip
    local function at(stem, up) return x + stem[1] + (stem[2] - stem[1]) * up * up, y - stem[3] * up end
    for pass = faded and 2 or 1, 2 do
        Kit.set(pass == 1 and 0x000000 or 0xa3b862, alpha)
        love.graphics.setLineWidth(pass == 1 and 5 or 2.6)
        for _, stem in ipairs(STEMS) do
            local x1, y1 = at(stem, 0)
            local x2, y2 = at(stem, 0.5)
            local x3, y3 = at(stem, 1)
            love.graphics.line(x1, y1, x2, y2, x3, y3)
        end
    end
    love.graphics.setLineWidth(1)
    Kit.set(0x5d7038, alpha) -- the joints
    for _, stem in ipairs(STEMS) do
        for k = 1, 4 do
            local jx, jy = at(stem, k * 0.17)
            love.graphics.line(jx - 2, jy, jx + 2, jy)
        end
    end
    -- Bunches of long thin leaves that hang from the upper joints
    for pass = faded and 2 or 1, 2 do
        local grow = pass == 1 and 1.2 or 0
        for i, stem in ipairs(STEMS) do
            for k = 0, 3 do
                local lx, ly = at(stem, 0.55 + k * 0.15)
                for leaf = -1, 1 do
                    local side = leaf == 0 and ((i + k) % 2 * 2 - 1) or leaf
                    local out, down = leaf == 0 and 6 or 13, leaf == 0 and 11 or 5 + (i + k) % 3 * 2
                    Kit.set(pass == 1 and 0x000000 or (i + k + leaf) % 3 == 0 and 0x8fb06a or 0x557a42, alpha)
                    love.graphics.polygon("fill", lx, ly - 1.4 - grow, lx + side * out * 0.5, ly + down * 0.3 - 2 - grow,
                        lx + side * (out + grow), ly + down + grow, lx + side * out * 0.4, ly + down * 0.5 + 1.6 + grow)
                end
            end
        end
    end
end

local PLANTS = {
    bush = function(x, y)
        for _, layer in ipairs({ { 0x000000, 1.5 }, { 0x4d6b3e, 0 } }) do
            Kit.set(layer[1])
            love.graphics.circle("fill", x - 6, y + 2, 7 + layer[2])
            love.graphics.circle("fill", x + 6, y + 2, 7 + layer[2])
            love.graphics.circle("fill", x, y - 4, 8 + layer[2])
        end
        Kit.set(0x6f8f57)
        love.graphics.circle("fill", x - 2, y - 6, 4)
        love.graphics.circle("fill", x - 8, y + 1, 2.5)
        love.graphics.circle("fill", x + 5, y, 2.5)
    end,
    reeds = function(x, y)
        for i = -2, 2 do
            local lean, high = i * 2.2, 15 - math.abs(i) * 2.5
            Kit.set(0x2f4030)
            love.graphics.polygon("fill", x + i * 2 - 1.8, y + 4, x + i * 2 + 1.8, y + 4, x + i * 2 + lean, y + 4 - high - 1.5)
            Kit.set(i % 2 == 0 and 0x9aa85a or 0x7d9447)
            love.graphics.polygon("fill", x + i * 2 - 0.9, y + 4, x + i * 2 + 0.9, y + 4, x + i * 2 + lean, y + 4 - high)
        end
    end,
    rock = function(x, y)
        Kit.set(0x000000)
        love.graphics.polygon("fill", x - 8, y + 5, x - 5, y - 4, x + 2, y - 6, x + 8, y, x + 5, y + 6)
        Kit.set(0x969a92)
        love.graphics.polygon("fill", x - 6, y + 4, x - 4, y - 3, x + 2, y - 4.5, x + 6, y, x + 4, y + 4.5)
    end,
}

-- What stands on the field is cut into pieces, each with `base`, the y where it touches the ground. Pieces, men and
-- the horse are drawn from the smallest base to the largest, so whatever is nearer the viewer covers what is behind.
-- half, tall: how far it reaches to each side and up, to know when it is on the screen
local function piece(list, x, base, draw, half, tall)
    local new = { x = x, base = base, draw = draw, half = half or 20, tall = tall or 42 }
    table.insert(list, new)
    return new
end

local function whole(draw)
    return function(list, r)
        piece(list, r.x + r.w / 2, r.y + r.h, function() draw(r) end)
    end
end

local function fence(iron)
    return function(list, r)
        local count = math.max(1, math.floor(r.h / 9))
        for i = 0, count do
            local x, y = r.x + r.w / 2 + (i % 2) * 4 - 2, r.y + r.h * i / count
            piece(list, x, y + 1, function() stake(x, y - 6, iron) end)
        end
    end
end

-- One keg or pot of a set
local function single(one, below)
    return function(list, r)
        local x, y = r.x + r.w / 2, r.y + r.h / 2
        piece(list, x, y + below, function() one(x, y - 70 * (r.drop or 0) ^ 2) end) -- drop: 1 to 0, falling in
    end
end

local PIECES = {
    wood = fence(false),
    iron = fence(true),
    boulder = whole(boulder),
    bamboo = function(list, r)
        local new
        new = piece(list, r.x + r.w / 2, r.y + r.h, function() bamboo(r, new.faded) end, 32, 74)
        new.hides = true
    end,
    cuma = whole(crossed),
    crate = whole(crate),
    kegs = single(keg, 6),
    pots = single(pot, 7),
    -- A gate of heavy planks with iron bands. Its two halves meet in the middle as r.shut goes from 0 to 1.
    door = function(list, r)
        local count = math.floor(r.h / 10)
        for i = 0, count - 1 do
            local y = r.y + r.h * (i + 1) / count
            local fromEnd = math.min(i + 0.5, count - i - 0.5) / (count / 2)
            piece(list, r.x + r.w / 2, y, function()
                if fromEnd > r.shut then return end
                box(r.x, y - 26, r.w, 27, 0x6b4a2c)
                Kit.set(0x9a7040)
                love.graphics.rectangle("fill", r.x + 1, y - 25, r.w - 2, 9)
                Kit.set(0x3b4147)
                love.graphics.rectangle("fill", r.x + 1, y - 11, r.w - 2, 3)
            end)
        end
    end,
    -- Closing stakes, thrown across a gap in a fence behind him. A red pennant: no way back.
    bar = function(list, r)
        local count = math.ceil(r.h / 16)
        for i = 1, count do
            local y = r.y + r.h * i / count
            piece(list, r.x + r.w / 2, y, function()
                closing(r.x + r.w / 2, y - 70 * (r.drop or 0) ^ 2)
            end)
        end
        -- One pennant over the middle of the gap, on a pole of its own
        local y = r.y + r.h * math.ceil(count / 2) / count
        piece(list, r.x + r.w / 2, y + 0.5, function() pennant(r.x + r.w / 2, y - 70 * (r.drop or 0) ^ 2) end, 20, 56)
    end,
    barricade = function(list, r)
        for x = r.x, r.x + r.w - 9, 9 do
            piece(list, x, r.y + r.h, function() box(x, r.y - 7, 9, 16, 0x9a7040) end)
        end
    end,
    -- A fort wall: the walk along the top, and the face towards the viewer
    wall = function(list, r)
        local HIGH = 16
        piece(list, r.x + r.w / 2, r.y + r.h, function()
            box(r.x, r.y - HIGH, r.w, r.h, 0x7d8178)
            box(r.x, r.y + r.h - HIGH - 1, r.w, HIGH + 1, 0x5f635c)
            Kit.set(0x4a4d47)
            for x = r.x + 10, r.x + r.w - 6, 18 do
                love.graphics.line(x, r.y + r.h - HIGH + 1, x, r.y + r.h - HIGH / 2)
                love.graphics.line(x - 7, r.y + r.h - HIGH / 2, x - 7, r.y + r.h - 2)
            end
            love.graphics.line(r.x + 1, r.y + r.h - HIGH / 2, r.x + r.w - 1, r.y + r.h - HIGH / 2)
        end, r.w / 2 + 2, r.h + HIGH + 2)
    end,
}

local fixed -- the pieces of everything that never breaks, worked out once
local broken = setmetatable({}, { __mode = "k" }) -- and of each crate, keg and pot
local function piecesOf(r)
    if not broken[r] then
        broken[r] = {}
        PIECES[r.kind](broken[r], r)
    end
    return broken[r]
end

-- The pieces of one thing on its own, for the test that measures the drawing against what stops the horse
function Art.pieces(r)
    local list = {}
    PIECES[r.kind](list, r)
    return list
end

-- Everything standing within the screen, unsorted. people: a list of { x, y }; bamboo in front of them is faded.
function Art.standing(cx, cy, breakables, people)
    if not fixed then
        fixed = {}
        for _, r in ipairs(Map.solids) do
            if PIECES[r.kind] then PIECES[r.kind](fixed, r) end
        end
        for _, plant in ipairs(Map.plants) do
            piece(fixed, plant.x, plant.y + 1, function()
                love.graphics.push()
                love.graphics.translate(plant.x, plant.y)
                love.graphics.scale(plant.size)
                PLANTS[plant.kind](0, plant.kind == "bush" and -8 or -4)
                love.graphics.pop()
            end)
        end
    end
    local list = {}
    local function add(pieces)
        for _, p in ipairs(pieces) do
            if p.x + p.half > cx and p.x - p.half < cx + 240 and p.base > cy - 2 and p.base - p.tall < cy + 240 then
                if p.hides then
                    p.faded = false
                    for _, one in ipairs(people) do
                        if one.y < p.base and one.y > p.base - 66 and math.abs(one.x - p.x) < 26 then p.faded = true end
                    end
                end
                table.insert(list, p)
            end
        end
    end
    add(fixed)
    for _, r in ipairs(breakables) do add(piecesOf(r)) end
    return list
end

-- A bush with a man in it. shake: 0 still, up to 1 just before he springs out
function Art.hide(x, y, shake, time)
    love.graphics.push()
    love.graphics.translate(x + math.sin(time * 40) * 5 * shake, y)
    love.graphics.scale(1.15 + 0.12 * math.sin(time * 27) * shake, 1.15 - 0.12 * math.sin(time * 27) * shake)
    PLANTS.bush(0, -8)
    love.graphics.pop()
    if shake <= 0 then return end
    for i = 0, 9 do -- leaves fly off it
        local t = (time * 1.8 + i / 10) % 1
        local a = math.pi * (0.05 + 0.9 * i / 9) -- fanned out over the top
        local lx = x + math.cos(a) * (10 + 16 * t)
        local ly = y - 12 - math.sin(a) * (10 + 22 * t) + 18 * t * t
        Kit.set(0x000000, 1 - t)
        love.graphics.ellipse("fill", lx, ly, 4.5, 3)
        Kit.set(i % 2 == 0 and 0xc4dc8a or 0x8fb06a, 1 - t)
        love.graphics.ellipse("fill", lx, ly, 3.2, 1.8)
    end
end

function Art.drawSorted(list)
    for i, p in ipairs(list) do p.order = i end -- so two at the same depth never swap places
    table.sort(list, function(a, b)
        if a.base ~= b.base then return a.base < b.base end
        return a.order < b.order
    end)
    for _, p in ipairs(list) do p.draw() end
end

-- Cửa Cầu Dền and the earth rampart on either side of it
local function gate(left)
    local x = Map.gate
    if left > x + 60 then return end
    local top, bottom = Map.banks(x)
    local middle = Map.start[2]
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 62, top - 60, 62, bottom - top + 120, 8, 8)
    Kit.set(0x7a6240)
    love.graphics.rectangle("fill", x - 62, top - 59, 60, bottom - top + 118, 8, 8)
    Kit.set(0x94794f)
    love.graphics.rectangle("fill", x - 52, top - 50, 30, bottom - top + 100, 6, 6)
    -- The broken gap, with rubble
    Kit.set(0x3a2c20)
    love.graphics.polygon("fill", x - 62, middle - 34, x - 2, middle - 48, x + 4, middle - 20, x + 2, middle + 26,
        x - 4, middle + 46, x - 62, middle + 36)
    for i = 0, 11 do
        box(x - 44 + (i * 31) % 62, middle - 40 + (i * 47) % 80, 5 + i % 4, 4 + i % 3, 0x94794f)
    end
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 24, middle - 72, 76, 14, 2, 2)
    Kit.text("Cửa Cầu Dền", x + 14, middle - 72, { size = 9, width = 76, color = { 1, 1, 1, 1 } })
end

-- The ground, and what lies flat on it. `cx`, `cy`: the top left corner of the screen.
function Art.map(cx, cy, time)
    local left, right, top, bottom = cx, cx + 240, cy, cy + 240
    ground(left, right, top, bottom, time)
    road(left, right)
    fort(left)
    gate(left)
    for _, patch in ipairs(Map.patches) do -- churned earth, so the player sees where the caltrops reach
        Kit.set(MUD, 0.45)
        love.graphics.circle("fill", patch.x, patch.y, 27)
    end
    Kit.set(0x000000)
    for _, c in ipairs(Map.caltrops) do
        if c.x > left and c.x < right then
            love.graphics.line(c.x - 3, c.y + 2, c.x, c.y - 1, c.x + 3, c.y + 2)
            love.graphics.line(c.x, c.y - 4, c.x, c.y - 1)
        end
    end
end

-- Khinh kỵ: a lighter, darker horse than the general's, and a rider in green with a level lance and no helmet
local function horseman(man, alpha)
    local facing = man.facing or -1
    local gallop = man.charge and math.sin(man.charge * 22) * 3 or 0
    love.graphics.push()
    love.graphics.translate(0, -3)
    love.graphics.scale(facing, 1)
    if man.aiming then love.graphics.rotate(-0.35) end -- the horse rears before it charges
    Kit.set(0x000000, alpha)
    love.graphics.ellipse("fill", 0, 0, 9.5, 6)
    love.graphics.polygon("fill", 5, -3, 9, -11, 15, -6, 9, 2)
    love.graphics.setLineWidth(2)
    love.graphics.line(-6, 3, -7 + gallop, 9)
    love.graphics.line(6, 3, 7 - gallop, 9)
    love.graphics.line(-9, -2, -14, 3 + gallop)
    love.graphics.line(-7, -8, 24, -5)
    love.graphics.setLineWidth(1)
    Kit.set(0x4d5257, alpha)
    love.graphics.ellipse("fill", 0, 0, 8.5, 5)
    love.graphics.polygon("fill", 6, -3, 9, -9.5, 13.5, -6, 8.5, 1)
    Kit.set(0xdfe6e4, alpha)
    love.graphics.polygon("fill", 22, -7.5, 29, -4.5, 22, -2.5)
    Kit.set(0x000000, alpha)
    love.graphics.rectangle("fill", -5, -12, 9, 11)
    love.graphics.rectangle("fill", -4, -18, 7, 7)
    Kit.set(0x3d5c4a, alpha)
    love.graphics.rectangle("fill", -4, -11, 7, 9)
    Kit.set(0xd3b988, alpha)
    love.graphics.rectangle("fill", -3, -16, 5, 4)
    love.graphics.pop()
end

-- The side of him that is free: away from his gun, otherwise his left
local function knifeSide(man)
    local at = 0
    if man.kind == "captain" then at = man.heading or math.pi
    elseif man.kind == "gun" then at = man.barrel or 0 end
    return math.cos(at) < 0 and 1 or -1
end

-- How long each kind's knife blade is. Spearmen carry none.
Art.KNIFE = { gun = 5, pot = 5, captain = 7 }

-- A short knife in his hand on side -1 (his left) or 1, drawn out by `out` from 0 to 1. Black outline, bright blade.
-- `long`: the blade's length. `size`: how big the man is.
local function knife(side, out, alpha, long, size)
    local hx, hy = side * 5 * size, 2 * size
    local dx, dy = side * 0.45, -0.9 -- up and outward
    local length = long * out
    if length <= 0 then return end
    local tx, ty = hx + dx * length, hy + dy * length
    Kit.set(0x000000, alpha)
    love.graphics.setLineWidth(4 * size)
    love.graphics.line(hx, hy, tx, ty)
    Kit.set(0xdfe6e4, alpha)
    love.graphics.setLineWidth(2 * size)
    love.graphics.line(hx, hy, tx, ty)
    Kit.set(0x6b4a2e, alpha)
    love.graphics.setLineWidth(3 * size)
    love.graphics.line(hx, hy, hx - dx * 3 * size, hy - dy * 3 * size)
    love.graphics.setLineWidth(1)
end

-- The captain of the fort: a head taller than his men, in iron plates until they are blown off him, with a short wide gun
local function captain(man, alpha, out)
    local plated = (man.armor or 0) > 0
    Kit.set(0x000000, alpha)
    love.graphics.rectangle("fill", -7, -10, 14, 17)
    love.graphics.polygon("fill", -8, -15, 0, -24, 8, -15, 6, -8, -6, -8)
    Kit.set(plated and 0x8f999e or 0x8a3f5a, alpha)
    love.graphics.rectangle("fill", -6, -7, 12, 13)
    if plated then
        Kit.set(0x59626a, alpha)
        for i = 0, 2 do love.graphics.line(-6, -4 + i * 4, 6, -4 + i * 4) end
        if man.armor < 2 then -- cracked
            Kit.set(0x000000, alpha)
            love.graphics.line(-4, -7, 0, -2, -2, 1, 3, 6)
        end
    end
    Kit.set(0xd3b988, alpha)
    love.graphics.rectangle("fill", -4, -14, 8, 6)
    Kit.set(plated and 0xb4bcc0 or 0x6e5138, alpha)
    love.graphics.polygon("fill", -6.5, -14, 0, -22, 6.5, -14)
    local at = man.heading or math.pi
    Kit.set(0x000000, alpha)
    love.graphics.setLineWidth(6)
    love.graphics.line(0, -2, math.cos(at) * 15, math.sin(at) * 15 - 2)
    Kit.set(0xa87c4a, alpha)
    love.graphics.setLineWidth(3)
    love.graphics.line(0, -2, math.cos(at) * 14, math.sin(at) * 14 - 2)
    love.graphics.setLineWidth(1)
    if out then knife(knifeSide(man), out, alpha, Art.KNIFE.captain, 1.4) end
end

-- Where his shot will spread, on the ground. t: from 0 taking aim to 1 firing
function Art.spread(man, half, reach, t)
    Kit.set(0x9d4e3d, 0.15 + 0.25 * t)
    love.graphics.arc("fill", man.x, man.y, reach, man.heading - half, man.heading + half, 24)
    Kit.set(0x9d4e3d, 0.9)
    love.graphics.arc("line", man.x, man.y, reach * t, man.heading - half, man.heading + half, 24)
end

-- The plates he has left, over his head
function Art.plates(x, y, count)
    for i = 1, 3 do
        local px = x - 18 + i * 9
        Kit.set(0x000000)
        love.graphics.polygon("fill", px - 4, y - 4, px + 4, y - 4, px + 4, y + 1, px, y + 5, px - 4, y + 1)
        Kit.set(i <= count and 0xb4bcc0 or 0x4a443c)
        love.graphics.polygon("fill", px - 3, y - 3, px + 3, y - 3, px + 3, y + 0.5, px, y + 3.5, px - 3, y + 0.5)
    end
end

-- What a man's hands show. For a spearman: "upright" (touching him is safe), "low" (it is not: the spear points at the
-- horse), "warn" (drawn back, about to dash) or "dash". For the others: "knife" and its length, or nothing. `out`: as for
-- Art.soldier.
function Art.weapon(man, out)
    if man.kind == "horse" then return "lance" end
    if man.kind == "gun" or man.kind == "pot" or man.kind == "captain" then
        if out then return "knife", Art.KNIFE[man.kind] end
        return nil
    end
    if man.thrust then return "dash" end
    if man.aiming then return "warn" end
    return out and "low" or "upright"
end

-- A spear along the angle `at` through (ox, oy), from `back` behind it to `front` ahead, with a steel head
local function spear(ox, oy, at, back, front, alpha)
    local dx, dy = math.cos(at), math.sin(at)
    Kit.set(0x000000, alpha)
    love.graphics.setLineWidth(3)
    love.graphics.line(ox - dx * back, oy - dy * back, ox + dx * front, oy + dy * front)
    love.graphics.setLineWidth(1)
    local bx, by = ox + dx * (front - 5), oy + dy * (front - 5)
    love.graphics.polygon("fill", bx - dy * 3.2, by + dx * 3.2, ox + dx * (front + 2), oy + dy * (front + 2),
        bx + dy * 3.2, by - dx * 3.2)
    Kit.set(0xdfe6e4, alpha)
    love.graphics.polygon("fill", bx - dy * 1.8, by + dx * 1.8, ox + dx * front, oy + dy * front,
        bx + dy * 1.8, by - dx * 1.8)
end

-- One of the Mạc. man.kind: "spear" or nil for a spearman, "gun", "pot", "horse" or "captain". man.aiming: he is about
-- to attack, a gunner towards man.heading. lean: radians he has tipped over. out: how far his knife is drawn out, or a
-- spearman's spear brought down towards the angle `look`, 0 to 1; nil when touching him does not hurt.
function Art.soldier(x, y, man, lean, alpha, out, look)
    local gun, pot = man.kind == "gun", man.kind == "pot"
    local weapon = Art.weapon(man, out)
    love.graphics.push()
    love.graphics.translate(x, y - 5)
    -- He leans back as he gathers himself, and throws himself forward in the dash
    local tip = weapon == "warn" and -0.3 or weapon == "dash" and 0.45 or 0
    love.graphics.rotate((lean or 0) + tip * (tip ~= 0 and math.cos(man.heading) or 0))
    if man.kind == "horse" then
        horseman(man, alpha)
        love.graphics.pop()
        return
    elseif man.kind == "captain" then
        captain(man, alpha, out)
        love.graphics.pop()
        return
    end
    Kit.set(0x000000, alpha)
    love.graphics.rectangle("fill", -4, -6, 8, 12)
    if pot then
        -- Arms up when he is about to throw, otherwise the pot is at his side
        local px, py = man.aiming and 0 or 6, man.aiming and -13 or 0
        love.graphics.circle("fill", px, py, 5)
        Kit.set(0x7d9447, alpha)
        love.graphics.circle("fill", px, py, 4)
        Kit.set(0x000000, alpha)
        love.graphics.rectangle("fill", px - 2, py - 6, 4, 2)
    elseif gun then
        -- Long enough to read where it points: that is the only sign of where the shot will go
        local at = man.barrel or -math.pi / 4
        local dx, dy = math.cos(at), math.sin(at)
        love.graphics.setLineWidth(4)
        love.graphics.line(-dx * 4, -dy * 4, dx * 19, dy * 19)
        Kit.set(0xb4bcc0, alpha)
        love.graphics.setLineWidth(2)
        love.graphics.line(dx * 3, dy * 3, dx * 18, dy * 18)
        love.graphics.setLineWidth(1)
    end
    Kit.set(gun and 0x9d4e3d or pot and 0xc9a24a or 0x3d5c4a, alpha)
    love.graphics.rectangle("fill", -3, -1, 6, 6)
    Kit.set(0xd3b988, alpha)
    love.graphics.rectangle("fill", -2, -5, 4, 4)
    if weapon == "upright" then
        spear(5, 0, -math.pi / 2, 6, 14, alpha)
    elseif weapon == "low" then -- it comes down towards the horse as `out` goes to 1
        local turn = ((look or math.pi) + math.pi / 2 + math.pi) % (2 * math.pi) - math.pi
        spear(5 * (1 - out), 1 * out, -math.pi / 2 + turn * out, 6, 14, alpha)
    elseif weapon == "warn" then -- drawn right back, the butt far behind him
        spear(0, 1, man.heading, 15, 7, alpha)
    elseif weapon == "dash" then -- at the full stretch of his arms
        spear(0, 1, man.heading, 3, 17, alpha)
    elseif weapon == "knife" then
        knife(knifeSide(man), out, alpha, Art.KNIFE[man.kind], 1)
    end
    love.graphics.pop()
end

-- The dust a dash leaves, from where he set off to where he is, and streaks behind him while it is fresh. t: 0 to 1.
function Art.dash(dust, t)
    local dx, dy = dust.x2 - dust.x, dust.y2 - dust.y
    local far = math.sqrt(dx * dx + dy * dy)
    if far < 2 then return end
    for i = 0, 3 do
        local at = i / 4
        Kit.set(0x6b5a40, 0.55 * (1 - t))
        love.graphics.circle("fill", dust.x + dx * at, dust.y + dy * at + 1, 3 + i * 0.3 + 5 * t)
        Kit.set(0xf2ead2, 0.95 * (1 - t))
        love.graphics.circle("fill", dust.x + dx * at, dust.y + dy * at, 2 + i * 0.3 + 4 * t)
    end
    if t < 0.5 then
        Kit.set(0x000000, 0.7 * (1 - 2 * t))
        local ux, uy = dx / far, dy / far
        for side = -1, 1 do
            local x, y = dust.x2 - ux * 8 - uy * 6 * side, dust.y2 - 6 - uy * 8 + ux * 6 * side
            love.graphics.line(x, y, x - ux * 11, y - uy * 11)
        end
    end
end

-- Lit kegs: the reach of the blast on the ground. `left`: how much of the fuse is left, from 1 to 0
function Art.reach(x, y, radius, left)
    Kit.set(0x9d4e3d, 0.25 + 0.2 * (1 - left))
    love.graphics.circle("fill", x, y, radius, 40)
    Kit.set(0x9d4e3d)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", x, y, radius, 40)
    love.graphics.setLineWidth(1)
end

-- and a spark on top that spits faster as the fuse runs out
function Art.spark(x, y, left, time)
    local sx, sy = x + 12 * left, y - 13 - 6 * left
    Kit.set(0x000000)
    love.graphics.line(x, y - 11, sx, sy)
    local spit = 3 + 2 * math.abs(math.sin(time * (20 + 25 * (1 - left))))
    Kit.set(0xf0c656)
    love.graphics.circle("fill", sx, sy, spit)
    Kit.set(0xffffff)
    love.graphics.circle("fill", sx, sy, spit / 2)
end

-- A keg thrown by a blast: its shadow, and the keg on its arc with its fuse burning. t: from 0 thrown to 1 landing
function Art.flying(one, t)
    local x, y = one.x1 + (one.x2 - one.x1) * t, one.y1 + (one.y2 - one.y1) * t
    Kit.set(0x000000, 0.3)
    love.graphics.ellipse("fill", x, y + 5, 6, 2.5)
    y = y - 36 * 4 * t * (1 - t)
    keg(x, y)
    Art.spark(x, y + 5, 1 - t, t * one.time)
end

-- A pot in the air: where it will land, its shadow and the pot. t: from 0 thrown to 1 landing
function Art.thrown(pot, radius, t)
    local x, y = pot.x1 + (pot.x2 - pot.x1) * t, pot.y1 + (pot.y2 - pot.y1) * t
    Kit.set(0x7d9447, 0.15 + 0.2 * t)
    love.graphics.circle("fill", pot.x2, pot.y2, radius, 32)
    Kit.set(0x4d6b3e, 0.9)
    love.graphics.circle("line", pot.x2, pot.y2, radius, 32)
    Kit.set(0x000000, 0.3)
    love.graphics.ellipse("fill", x, y, 5, 2)
    y = y - 14 * (1 - t) - 45 * 4 * t * (1 - t)
    Kit.set(0x000000)
    love.graphics.circle("fill", x, y, 6)
    Kit.set(0x7d9447)
    love.graphics.circle("fill", x, y, 5)
end

-- The cloud out of the pots: it swells, hangs and thins out
function Art.cloud(x, y, radius, age, life)
    local size = math.min(1, age / 0.35)
    size = 1 - (1 - size) ^ 2
    local alpha = 0.42 * math.min(1, (life - age) / 0.8)
    for i = 0, 11 do
        local a = i * 2.4 + age * 0.25
        local r = radius * 0.7 * size * math.sqrt(i / 11)
        Kit.set(i % 2 == 0 and 0x7d9447 or 0xa9b96a, alpha)
        love.graphics.circle("fill", x + math.cos(a) * r, y + math.sin(a) * r, radius * 0.32 * size)
    end
end

-- Stars round the head of a man who cannot fight
function Art.daze(x, y, time)
    for i = 0, 2 do
        local a = time * 5 + i * 2 * math.pi / 3
        local sx, sy = x + math.cos(a) * 7, y - 15 + math.sin(a) * 2.5
        Kit.set(0x000000)
        love.graphics.circle("fill", sx, sy, 2.4)
        Kit.set(0xf0c656)
        love.graphics.circle("fill", sx, sy, 1.5)
    end
end

-- The long đao: a shaft with a broad blade that curves back and widens towards the tip, about two fifths of
-- its length, after the one kept at the Mạc memorial in Hải Phòng. `turn`: 1 or -1, the side of the edge.
function Art.longDao(x, y, angle, turn)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(angle)
    love.graphics.scale(1, turn)
    Kit.set(0x000000)
    love.graphics.setLineWidth(3)
    love.graphics.line(-9, 0, 13, 0)
    Kit.set(0x7a2f28)
    love.graphics.setLineWidth(1)
    love.graphics.line(-8, 0, 13, 0)
    Kit.set(0x000000)
    love.graphics.polygon("fill", 12, -2.5, 20, -3, 29, -7.5, 27, 0)
    love.graphics.polygon("fill", 12, -2.5, 27, 0, 20, 4.5, 12, 3)
    Kit.set(0xdfe6e4)
    love.graphics.polygon("fill", 13, -1.3, 20, -1.8, 27.5, -5.8, 26, -0.3)
    love.graphics.polygon("fill", 13, -1.3, 26, -0.3, 20, 3.2, 13, 2)
    Kit.set(0xf0c656) -- the bronze collar
    love.graphics.rectangle("fill", 11, -2, 2.5, 4)
    love.graphics.pop()
end

-- Where the beard hangs from
function Art.chin(x, y, facing) return x + 3 * facing, y - 19 end

-- A jump the horse has: filled 1 ready, under 1 on its way back, nil waiting its turn. Told apart by shape: a solid
-- shoe with its nail holes, a thin one with part gone solid, and a broken outline.
local SHOE = { -4.5, 6, -5, 0 } -- a horseshoe, open at the bottom: left heel, round the toe, right heel
for i = 1, 11 do
    local a = math.pi + math.pi * i / 12
    SHOE[#SHOE + 1], SHOE[#SHOE + 2] = math.cos(a) * 5, math.sin(a) * 5.5
end
for _, v in ipairs({ 5, 0, 4.5, 6 }) do SHOE[#SHOE + 1] = v end

function Art.horseshoe(x, y, filled)
    love.graphics.push()
    love.graphics.translate(x, y)
    local points = #SHOE / 2
    local function run(width, color, from, to)
        love.graphics.setLineWidth(width)
        Kit.set(color)
        for i = from, to - 1 do
            love.graphics.line(SHOE[2 * i - 1], SHOE[2 * i], SHOE[2 * i + 1], SHOE[2 * i + 2])
            love.graphics.circle("fill", SHOE[2 * i + 1], SHOE[2 * i + 2], width / 2.4)
        end
    end
    if filled == 1 then
        run(3.4, 0x3a2e24, 1, points)
        Kit.set(0xfdf6e3)
        for _, i in ipairs({ 3, 5, 11, 13 }) do love.graphics.circle("fill", SHOE[2 * i - 1], SHOE[2 * i], 0.7) end
    elseif filled then
        run(1, 0x3a2e24, 1, points)
        run(3.4, 0x9a7040, 1, 1 + math.floor(filled * (points - 1)))
    else
        love.graphics.setLineWidth(1)
        Kit.set(0x3a2e24, 0.7)
        for i = 1, points - 1, 2 do
            love.graphics.line(SHOE[2 * i - 1], SHOE[2 * i], SHOE[2 * i + 1], SHOE[2 * i + 2])
        end
    end
    love.graphics.pop()
    love.graphics.setLineWidth(1)
end

-- Dust where he comes down. t: 0 on landing, 1 gone
function Art.dust(x, y, t)
    Kit.set(0xe6dcc0, 0.9 * (1 - t))
    for side = -1, 1, 2 do
        for i = 1, 3 do
            love.graphics.circle("fill", x + side * (6 + i * 4 + 8 * t), y - i + 2 - 5 * t, 4 - i * 0.7)
        end
    end
end

-- x, y: where the hooves touch the ground, or would if he were not `lift` above it
function Art.rider(x, y, facing, gallop, splash, beard, blade, turn, lift)
    Kit.set(0x000000, 0.18)
    love.graphics.ellipse("fill", x, y, 13 - (lift or 0) / 6, 4)
    y = y - 9 - (lift or 0)
    -- Held behind his shoulder at rest, and over the horse when it swings
    Art.longDao(x - 7 * facing, y - 6, blade, turn)
    if splash then
        Kit.set(0xdfe9e4, 0.8)
        love.graphics.ellipse("line", x, y + 8, 11 + gallop, 4)
    end
    Kit.set(0x000000)
    love.graphics.ellipse("fill", x, y, 10, 6.5)
    love.graphics.polygon("fill", x + 5 * facing, y - 3, x + 10 * facing, y - 11, x + 16 * facing, y - 6,
        x + 10 * facing, y + 2)
    love.graphics.setLineWidth(2)
    love.graphics.line(x - 6, y + 3, x - 7 + gallop, y + 11)
    love.graphics.line(x + 6, y + 3, x + 7 - gallop, y + 11)
    love.graphics.line(x - 9 * facing, y - 2, x - 14 * facing, y + 4 + gallop)
    love.graphics.setLineWidth(1)
    Kit.set(0x6e5138)
    love.graphics.ellipse("fill", x, y, 9, 5.5)
    love.graphics.polygon("fill", x + 6 * facing, y - 3, x + 10 * facing, y - 9.5, x + 14.5 * facing, y - 6,
        x + 9 * facing, y + 1)
    -- The general
    box(x - 5, y - 11, 10, 12, 0x9d4e3d)
    box(x - 4, y - 18, 8, 8, 0xd3b988)
    Kit.set(0x000000)
    love.graphics.polygon("fill", x - 6, y - 15, x - 4, y - 20, x, y - 24, x + 4, y - 20, x + 6, y - 15)
    Kit.set(0x8b8c86)
    love.graphics.polygon("fill", x - 4, y - 16, x - 3, y - 19, x, y - 22, x + 3, y - 19, x + 4, y - 16)
    beard:draw(Kit.set)
end

return Art
