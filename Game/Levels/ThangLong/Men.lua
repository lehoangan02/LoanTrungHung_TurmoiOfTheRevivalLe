-- The Mạc: how many hold each section, where each man starts, and how he drifts, notices the horse and forgets it
local Kit = require("Game.Levels.Kit")
local Map = require("Game.Levels.ThangLong.Map")
local Room = require("Game.Levels.ThangLong.Room")

local Men = {}

-- Section by section, west to east. `spear` are spearmen in the open and `ambush` spearmen in bushes (they take the
-- places in AMBUSHES, in order). Cut a number to make the level easier.
Men.ROSTER = {
    { spear = 4, ambush = 0, gun = 2, pot = 0, horse = 0 },
    { spear = 6, ambush = 3, gun = 3, pot = 2, horse = 0 },
    { spear = 3, ambush = 2, gun = 2, pot = 1, horse = 0 },
    { spear = 3, ambush = 2, gun = 2, pot = 1, horse = 0 },
    { spear = 3, ambush = 3, gun = 2, pot = 1, horse = 4 },
    { spear = 3, ambush = 0, gun = 3, pot = 1, horse = 3, captain = 1 },
}
-- Who stays away on Easy, section by section: a quarter of each kind (6 spearmen in the open, 2 from bushes, 4 gunners,
-- 1 thrower and 2 horsemen), which leaves 5, 10, 6, 6, 10 and 8 men. The captain stays.
Men.EASY = {
    { spear = 1 },
    { spear = 2, gun = 1, pot = 1 },
    { ambush = 1, gun = 1 },
    { spear = 1, gun = 1 },
    { spear = 1, ambush = 1, horse = 1 },
    { spear = 1, gun = 1, horse = 1 },
}
-- The bushes men wait in: how far east, and 1 for the north bank or -1 for the south
local AMBUSHES = { [2] = { { 9.9, 1 }, { 9.9, -1 }, { 7.9, 1 } }, [3] = { { 12.9, 1 }, { 11.95, -1 } },
    [4] = { { 14.9, 1 }, { 16.4, -1 } }, [5] = { { 19.9, -1 }, { 22.3, 1 }, { 23.6, -1 } } }

-- The captain walks from set to set of kegs and pots in the courtyard, close enough for each to reach him
Men.BEAT = { { 29.6, 4.9 }, { 32.2, 4.9 }, { 32.2, 3.3 }, { 29.6, 3.3 } }

local SEED = 1592
local APART = 60 -- the least room between two men at the start
local FROM_ENTRY = 80 -- and between a man and where the horse comes in or starts again
local RESTARTS = { { 14.5, 4.6 }, { 27.6, 4.1 } }
local ROAM = 58 -- how far a man drifts from the middle of his patch
-- kind -> speed, the shortest and longest leg in seconds, and how often he stands for one
local DRIFT = {
    spear = { 20, 0.8, 1.2, 0.08 }, pot = { 20, 0.8, 1.2, 0.08 }, gun = { 15, 0.8, 1.2, 0.35 },
    horse = { 24, 2, 3, 0 }, -- his legs are as long as his pacing line
}
local AHEAD_STEP = 0.1 -- men well off the screen are moved this often, not every frame
local SEE, RING_HEARD, BLAST_HEARD, BUMP, HORSE_BUMP = 50, 40, 120, 9, 14
local LOSE_AT, LOSE_AFTER, PUZZLED, KEEP_AT = 130, 5, 1, 90
Men.HOP, Men.GRACE = 0.25, 0.6 -- the start of surprise, and how long before the touch of a man just bumped can hurt
-- Room (see Room.lua): the least a man picks for himself, and how long he may be somewhere he cannot be caught before
-- he sets off out of it, and the room he is after then
local MARGIN, LINGER, CLEAR = 2, 0.4, 4
Men.MARGIN = MARGIN
Men.RING_HEARD, Men.BLAST_HEARD = RING_HEARD, BLAST_HEARD

-- Whether a man may start at a point of a section
local function fits(number, x, y, way, kind)
    if not Map.canStand(x, y) or Map.patchAt(x, y) or not way[math.floor(x / 10) * math.ceil(Map.height / 10) + math.floor(y / 10)] then
        return false
    end
    for _, patch in ipairs(Map.patches) do
        if Kit.distance(x, y, patch.x, patch.y) < 40 then return false end
    end
    for _, r in ipairs(Map.breakables) do
        if Kit.distance(x, y, r.x + r.w / 2, r.y + r.h / 2) < 28 then return false end
    end
    for _, n in ipairs({ number, number + 1 }) do
        local section = Map.sections[n]
        if section and Kit.distance(x, y, section.entry[1], section.entry[2]) < FROM_ENTRY then return false end
    end
    for _, at in ipairs(RESTARTS) do
        local rx, ry = Map.at(at[1], at[2])
        if Kit.distance(x, y, rx, ry) < FROM_ENTRY then return false end
    end
    -- Not out on the cleared ground beside the lane
    if number < #Map.sections then
        local top, bottom = Map.banks(x)
        if y < top or y > bottom then return false end
    end
    -- Nobody starts where a ring cannot catch him
    if Room.at(x, y, Map.breakables) < CLEAR then return false end
    -- A horseman needs room to pace
    return kind ~= "horse" or Map.canStand(x - 30, y) and Map.canStand(x + 30, y)
end

-- The ground a section's men are spread over: west, north, width and height
local function ground(number)
    local section, after = Map.sections[number], Map.sections[number + 1]
    local f = Map.fort
    if not after then
        local x, top = Map.at(f.left + f.wall, f.top - f.wall)
        local right, bottom = Map.at(f.right - f.wall, f.bottom + f.wall)
        return x + 28, top, right - x - 36, bottom - top -- clear of the west gate
    end
    local _, top = Map.at(0, 7.1)
    local _, bottom = Map.at(0, 1.1)
    local west = section.west + 22
    local east = number + 1 < #Map.sections and after.west - 20 or Map.at(f.left - 0.3, 0)
    return west, top, east - west, bottom - top
end

local placed -- where everyone starts, the same every time

-- The places without those `away` names (as Men.EASY does). The last of a kind to have been placed goes first, having
-- had the least room. Everyone else stands where he did.
local thinned = setmetatable({}, { __mode = "k" })
local function without(away)
    if thinned[away] then return thinned[away] end
    local left, list = {}, {}
    for number, count in ipairs(away) do
        left[number] = {}
        for kind, n in pairs(count) do left[number][kind] = n end
    end
    for i = #placed, 1, -1 do
        local man = placed[i]
        local kind, count = man.ambush and "ambush" or man.kind, left[man.section]
        if (count[kind] or 0) > 0 then
            count[kind] = count[kind] - 1
        else
            table.insert(list, 1, man)
        end
    end
    thinned[away] = list
    return list
end

-- The list of { x, y, section, kind, ambush }. away: who is left out, or nil for everyone.
function Men.places(away)
    if away then
        Men.places()
        return without(away)
    end
    if placed then return placed end
    placed = {}
    local random = love.math.newRandomGenerator(SEED)
    local function room(x, y)
        local least = math.huge
        for _, man in ipairs(placed) do least = math.min(least, Kit.distance(x, y, man.x, man.y)) end
        return least
    end
    for number, count in ipairs(Men.ROSTER) do
        for i = 1, count.ambush do
            local at = AMBUSHES[number][i]
            local x = Map.at(at[1], 0)
            local top, bottom = Map.banks(x)
            -- Clear of the bank's own bushes, so his is seen to shake
            table.insert(placed, { x = x, y = at[2] > 0 and top + 36 or bottom - 36, section = number, kind = "spear",
                ambush = true })
        end
        if count.captain then
            local x, y = Map.at(Men.BEAT[2][1], Men.BEAT[2][2])
            table.insert(placed, { x = x, y = y, section = number, kind = "captain" })
        end
    end
    for number, count in ipairs(Men.ROSTER) do
        local kinds = {}
        for _, kind in ipairs({ "horse", "spear", "gun", "pot" }) do
            for _ = 1, count[kind] do
                -- Horsemen first, since they are the hardest to fit. The others are mixed.
                local at = kind == "horse" and 1 or random:random(count.horse + 1, #kinds + 1)
                table.insert(kinds, at, kind)
            end
        end
        local way = Map.wayTo(Map.sections[number].entry[1], Map.sections[number].entry[2])
        local west, top, width, height = ground(number)
        for _, kind in ipairs(kinds) do
            -- Of many places, the one with the most room, so the men spread over the whole section
            local best, bx, by = -1, nil, nil
            for _ = 1, 600 do
                local x, y = west + random:random() * width, top + random:random() * height
                if fits(number, x, y, way, kind) then
                    local far = math.min(room(x, y), 4 * APART)
                    if far > best then best, bx, by = far, x, y end
                end
            end
            assert(bx, "no room for a man in section " .. number)
            table.insert(placed, { x = bx, y = by, section = number, kind = kind })
        end
    end
    return placed
end

-- Add the methods for drifting, noticing and forgetting to the level. hidden: whether something stands between two points.
function Men.install(Level, hidden)
    -- Whether a man fights. A lone man in a test, who holds no section, always does.
    function Level:noticed(enemy)
        return enemy.awake or not enemy.section
    end

    -- He sees the horse, hears it, or is run into. Men in sections ahead never do.
    function Level:notice(enemy)
        if enemy.awake then
            enemy.lost, enemy.gone = nil, 0
            return
        end
        if enemy.hiding or not enemy.section or enemy.section > self.section then return end
        enemy.awake, enemy.sees, enemy.gone, enemy.lost = true, true, 0, nil
        enemy.hop, enemy.grace = Men.HOP, Men.GRACE
        -- A moment to get his weapon up
        local wait = (enemy.kind == "gun" or enemy.kind == "pot") and 0.8 or 0.3
        enemy.reload = wait + love.math.random() * 0.8
    end

    -- Everyone within `radius` of a point notices
    function Level:alert(x, y, radius)
        for _, enemy in ipairs(self.enemies) do
            if Kit.distance(enemy.x, enemy.y, x, y) <= radius then self:notice(enemy) end
        end
    end

    local function calm(enemy)
        enemy.aiming, enemy.thrust = nil, nil
        if enemy.charge then enemy.charge, enemy.rest = nil, 1 end
    end

    -- Noticing the horse, and losing it: far off for long enough, then a moment of "?"
    function Level:senses(enemy, dt)
        enemy.grace = enemy.grace and math.max(0, enemy.grace - dt)
        enemy.hop = enemy.hop and math.max(0, enemy.hop - dt)
        if not enemy.section then return end
        local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
        if not enemy.awake then
            if far < (enemy.kind == "horse" and HORSE_BUMP or BUMP)
                or far < SEE and enemy.section <= self.section
                and not hidden(self.breakables, enemy.x, enemy.y, self.x, self.y) then
                self:notice(enemy)
            end
        elseif enemy.lost then
            if far < KEEP_AT then
                enemy.lost, enemy.gone = nil, 0
                return
            end
            enemy.lost = enemy.lost - dt
            if enemy.lost <= 0 then
                enemy.awake, enemy.lost, enemy.dir, enemy.leg = nil, nil, nil, nil
                enemy.home = { enemy.x, enemy.y }
            end
        else
            enemy.gone = far > LOSE_AT and (enemy.gone or 0) + dt or 0
            if enemy.gone >= LOSE_AFTER then
                enemy.lost = PUZZLED
                calm(enemy)
            end
        end
    end

    -- How much room there is for a man at a point
    function Level:room(x, y)
        return Room.at(x, y, self.breakables, self.changes)
    end

    -- A man on his way somewhere: coming after the horse, or queueing outside the fort. Room is not asked of him, nor
    -- of a lone man in a test, who holds no section.
    function Level:passing(enemy)
        return not enemy.section or enemy.entering or enemy.section < self.section or self:waiting(enemy)
            or self:shutOut(enemy)
    end

    -- Whether going to (x, y) would take him where he cannot be caught, or further into it
    function Level:crowds(enemy, x, y)
        if self:passing(enemy) then return false end
        local there = self:room(x, y)
        return there < MARGIN and there < self:room(enemy.x, enemy.y)
    end

    -- The nearest place with room, the further from the horse the better, and not past the horse if it can be helped
    local function wayOut(level, enemy)
        for r = 8, 96, 8 do
            local best, bx, by = -math.huge, nil, nil
            for i = 0, 15 do
                local a = i * math.pi / 8
                local x, y = enemy.x + math.cos(a) * r, enemy.y + math.sin(a) * r
                if Map.canStand(x, y) and not level:goesBack(enemy, x) and level:room(x, y) >= CLEAR then
                    local far = Kit.distance(x, y, level.x, level.y)
                    local mx, my = (enemy.x + x) / 2, (enemy.y + y) / 2
                    if Kit.distance(mx, my, level.x, level.y) < 22 then far = far - 200 end
                    if Map.patchAt(x, y) then far = far - 100 end
                    if far > best then best, bx, by = far, x, y end
                end
            end
            if bx then return bx, by end
        end
    end

    -- A man who has ended up where he cannot be caught (pushed, after a charge, when the stakes drop) walks back out.
    -- An attack under way is finished first. Returns whether he is busy with this.
    function Level:comeOut(enemy, speed, dt)
        if self:passing(enemy) or enemy.kind == "captain" then
            enemy.cramped, enemy.out = nil, nil
            return false
        end
        local room = self:room(enemy.x, enemy.y)
        if not enemy.out then
            enemy.cramped = room < 0 and (enemy.cramped or 0) + dt or nil
            if not enemy.cramped or enemy.cramped < LINGER or enemy.aiming or enemy.thrust or enemy.charge then
                return false
            end
        elseif room >= MARGIN then
            enemy.cramped, enemy.out, enemy.dir, enemy.leg = nil, nil, nil, nil
            if self:room(enemy.home[1], enemy.home[2]) < MARGIN then enemy.home = { enemy.x, enemy.y } end
            return false
        end
        enemy.home = enemy.home or { enemy.x, enemy.y }
        local out = enemy.out
        if out then out.time = out.time - dt end
        if not out or out.time <= 0 then
            local x, y = wayOut(self, enemy)
            if not x then return false end
            out = { x = x, y = y, time = 0.8 }
            enemy.out = out
        end
        if self:walk(enemy, out.x, out.y, speed, dt, true) then
            enemy.moving = 0.2
        else
            out.time = math.min(out.time, 0.2)
        end
        -- His next attack comes no later for this
        enemy.reload = enemy.reload and enemy.reload - dt
        enemy.rest = enemy.rest and math.max(0, enemy.rest - dt)
        return true
    end

    local function step(level, enemy, speed, dt)
        local x = enemy.x + math.cos(enemy.dir) * speed * dt
        local y = enemy.y + math.sin(enemy.dir) * speed * dt
        local home = enemy.home
        local off = Kit.distance(x, y, home[1], home[2])
        -- Not into caltrops, back over the start of a section, or further from his patch than he roams
        if (off > ROAM and off > Kit.distance(enemy.x, enemy.y, home[1], home[2]))
            or Map.canStand(enemy.x, enemy.y) and not Map.canStand(x, y)
            or Map.patchAt(x, y) and not Map.patchAt(enemy.x, enemy.y) or level:goesBack(enemy, x)
            or level:crowds(enemy, x, y)
            -- nor out through the shut east gate
            or x > Map.doors.east.x - 8 and x > enemy.x then
            return false
        end
        enemy.x, enemy.y = x, y
        if enemy.kind == "horse" and math.abs(math.cos(enemy.dir)) > 0.2 then enemy.facing = math.cos(enemy.dir) > 0 and 1 or -1 end
        return true
    end

    -- A man who has noticed nothing keeps moving about his patch in short legs, often turning back
    function Level:drift(enemy, dt)
        local cx, cy = self.camera.x, self.camera.y
        if enemy.x < cx - 60 or enemy.x > cx + 300 or enemy.y < cy - 60 or enemy.y > cy + 300 then
            enemy.slack = (enemy.slack or 0) + dt
            if enemy.slack < AHEAD_STEP then return end
            dt, enemy.slack = enemy.slack, 0
        end
        local speed, short, long, stands = unpack(DRIFT[enemy.kind] or DRIFT.spear)
        enemy.home = enemy.home or { enemy.x, enemy.y }
        -- Each starts part way through a leg of his own, so they are never in step
        enemy.leg = (enemy.leg or love.math.random() * long) - dt
        if enemy.leg <= 0 or enemy.dir == nil then
            enemy.leg = short + love.math.random() * (long - short)
            if enemy.kind == "horse" then
                -- Long pacing lines, to and fro across his patch
                enemy.side = -(enemy.side or (love.math.random() < 0.5 and 1 or -1))
                local hx = enemy.home[1] + enemy.side * 50 - enemy.x
                local hy = enemy.home[2] + love.math.random() * 8 - 4 - enemy.y
                enemy.dir, enemy.leg = math.atan2(hy, hx), math.sqrt(hx * hx + hy * hy) / speed
            elseif enemy.dir and love.math.random() < stands then
                enemy.dir = false -- he stands, but never twice running
            else
                local a
                local last = enemy.dir or enemy.last
                if last and love.math.random() < 0.45 then
                    a = last + math.pi + love.math.random() - 0.5
                else
                    a = love.math.random() * 2 * math.pi
                end
                local hx, hy = enemy.home[1] - enemy.x, enemy.home[2] - enemy.y
                if hx * hx + hy * hy > (ROAM * 0.7) ^ 2 then a = math.atan2(hy, hx) + love.math.random() - 0.5 end
                enemy.dir, enemy.last = a, a
            end
        end
        if not enemy.dir then return end
        if not step(self, enemy, speed, dt) then
            enemy.dir = enemy.dir + math.pi + love.math.random() - 0.5
            if not step(self, enemy, speed, dt) then
                enemy.dir = love.math.random() * 2 * math.pi
                enemy.last = enemy.dir
                return
            end
            enemy.last = enemy.dir
        end
        enemy.moving = 0.2
    end
end

return Men
