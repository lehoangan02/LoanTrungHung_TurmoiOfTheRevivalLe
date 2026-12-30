-- How the alerted men on foot stand round the horse. Each has a side of the horse of his own (`bearing`, fixed against the
-- map so that they do not all change places as the horse circles). The two spearmen whose turn it is come close; the
-- rest wait further out. Nobody walks into another's space, and two who are too near drift apart. Men who have noticed
-- nothing only keep from standing on each other, as before. A grid keeps it to near neighbours.
local Kit = require("Game.Levels.Kit")
local Map = require("Game.Levels.ThangLong.Map")

local Crowd = {}

local SPACE = 34 -- the room two alerted men keep: a little over the 30 they are meant to have
local HOLD = 32 -- a man does not walk nearer than this to another
local CALM = 13 -- and men who have noticed nothing, this
local PUSH, PUSH_CALM = 18, 15 -- px a second, the most a man is moved aside
-- How far from the horse each waits
local CLOSE = 48 -- a spearman whose turn it is: inside the reach of his dash, far enough for all of it
local WAIT = { spear = 80, gun = 105, pot = 92 }
local ENGAGED = 2 -- spearmen whose turn it is
local LOOK_EVERY = 0.3
local TURN_AWAY = 1.9 -- radians: with the horse this far round from his side, he picks another
local CELL = SPACE

local function foot(man) return man.kind ~= "horse" and man.kind ~= "captain" and not man.hiding end

local function spearman(man) return man.kind == nil or man.kind == "spear" end

local function off(a, b) return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi) end

-- Add the methods to the level. hidden: whether something stands between two points.
function Crowd.install(Level, hidden)
    -- Whether he is one of those who keep their distance: on foot, fighting, and on the horse's side of the fort's gate
    local function alerted(level, man)
        return foot(man) and level:noticed(man) and not man.lost and not level:waiting(man) and not level:shutOut(man)
    end

    local function rank(man)
        if man.aiming or man.thrust then return 3 end
        return man.engaged and 2 or 1
    end

    local function key(x, y) return math.floor(x / CELL) * 4096 + math.floor(y / CELL) end

    -- Put every man on foot in his square
    local function sort(level)
        local grid, used = level.grid, level.gridUsed
        if not grid then
            grid, used = {}, {}
            level.grid, level.gridUsed = grid, used
        end
        for i = #used, 1, -1 do
            local cell = grid[used[i]]
            for k = #cell, 1, -1 do cell[k] = nil end
            used[i] = nil
        end
        for _, man in ipairs(level.enemies) do
            if foot(man) then
                local at = key(man.x, man.y)
                local cell = grid[at]
                if not cell then
                    cell = {}
                    grid[at] = cell
                end
                if #cell == 0 then used[#used + 1] = at end
                cell[#cell + 1] = man
                man.alerted = alerted(level, man) or false
            end
        end
    end

    -- Whether stepping to (x, y) would take him into the space of another who is fighting. One whose turn it is does not
    -- wait for those who are waiting. A man coming in after the horse gives way only to those further along, so that the
    -- one in front never waits. Returns the man in the way, or nil.
    function Level:jostles(enemy, x, y)
        if not (self.grid and enemy.alerted) then return nil end
        local mine, along = rank(enemy), enemy.entering or enemy.section and enemy.section < self.section
        local column, row = math.floor(x / CELL), math.floor(y / CELL)
        for c = column - 1, column + 1 do
            for r = row - 1, row + 1 do
                local cell = self.grid[c * 4096 + r]
                for i = 1, cell and #cell or 0 do
                    local other = cell[i]
                    if other ~= enemy and other.alerted and rank(other) >= mine and (not along or other.x > enemy.x) then
                        local dx, dy = other.x - x, other.y - y
                        local far = dx * dx + dy * dy
                        if far < HOLD * HOLD then
                            local ox, oy = other.x - enemy.x, other.y - enemy.y
                            if far < ox * ox + oy * oy then return other end
                        end
                    end
                end
            end
        end
        return nil
    end

    -- Where he wants to stand
    function Level:post(enemy)
        local r = enemy.engaged and CLOSE or WAIT[enemy.kind] or WAIT.spear
        local b = enemy.bearing or math.atan2(enemy.y - self.y, enemy.x - self.x)
        return self.x + math.cos(b) * r, self.y + math.sin(b) * r
    end

    -- Whether there is standing room `r` from the horse on the side `b`, with nothing between
    local function free(level, b, r)
        local x, y = level.x + math.cos(b) * r, level.y + math.sin(b) * r
        return Map.canStand(x, y) and not Map.patchAt(x, y) and not hidden(level.breakables, x, y, level.x, level.y, false)
    end

    local takenAt, takenFar = {}, {}

    -- Give out the turns and the sides
    local function assign(level)
        -- The turns: those nearest to being ready, and no more than two
        local turns = 0
        for _, man in ipairs(level.enemies) do
            man.engaged = spearman(man) and (man.aiming or man.thrust) and true or false
            if man.engaged then turns = turns + 1 end
        end
        while turns < ENGAGED do
            local best, pick = math.huge, nil
            for _, man in ipairs(level.enemies) do
                if man.alerted and not man.engaged and spearman(man) then
                    local score = Kit.distance(man.x, man.y, level.x, level.y) / 40 + math.max(0, man.rest or 0)
                        + math.max(0, man.reload or 0) - (man.turn and 0.6 or 0)
                    if score < best then best, pick = score, man end
                end
            end
            if not pick then break end
            pick.engaged, turns = true, turns + 1
        end
        local taken = 0
        local function take(man)
            taken = taken + 1
            takenAt[taken], takenFar[taken] = man.bearing, WAIT[man.kind] or WAIT.spear
        end
        -- Those who have a side keep it, unless the horse has gone round them or something is now in the way
        for _, man in ipairs(level.enemies) do
            man.turn = man.engaged
            if not man.alerted then
                man.bearing = nil
            elseif man.bearing then
                local now = math.atan2(man.y - level.y, man.x - level.x)
                if off(now, man.bearing) > TURN_AWAY and Kit.distance(man.x, man.y, level.x, level.y) < 140
                    or not free(level, man.bearing, CLOSE) then
                    man.bearing = nil
                else
                    take(man)
                end
            end
        end
        for _, man in ipairs(level.enemies) do
            if man.alerted and not man.bearing and Kit.distance(man.x, man.y, level.x, level.y) < 240 then
                local now = math.atan2(man.y - level.y, man.x - level.x)
                local r = WAIT[man.kind] or WAIT.spear
                local best, pick = -math.huge, nil
                -- The side nearest his own that nobody has, or else the emptiest
                for k = 0, 16 do
                    local b = now + (k % 2 == 1 and 1 or -1) * math.ceil(k / 2) * 0.38
                    local gap = math.huge
                    for i = 1, taken do
                        if math.abs(takenFar[i] - r) < SPACE then gap = math.min(gap, off(b, takenAt[i]) * r) end
                    end
                    local score = math.min(gap, SPACE + 2) - math.ceil(k / 2) * 0.1
                    if score > best and free(level, b, CLOSE) then
                        best, pick = score, b
                        if gap >= SPACE + 2 then break end
                    end
                end
                man.bearing = pick
                if pick then take(man) end
            end
        end
    end

    -- Move him aside by (dx, dy), or along whichever of the two is open
    local function nudge(level, man, dx, dy)
        local now = (man.x - level.x) ^ 2 + (man.y - level.y) ^ 2
        for try = 1, 3 do
            local x, y = man.x + (try == 3 and 0 or dx), man.y + (try == 2 and 0 or dy)
            local far = (x - level.x) ^ 2 + (y - level.y) ^ 2
            if (far > 22 * 22 or far >= now) and Map.canStand(x, y) and not level:goesBack(man, x)
                and not level:crowds(man, x, y) then
                man.x, man.y = x, y
                return
            end
        end
    end

    -- Men on foot do not stand on top of each other, and those who are fighting spread out
    function Level:spread(dt)
        sort(self)
        self.lookIn = (self.lookIn or 0) - dt
        if self.lookIn <= 0 then
            self.lookIn = LOOK_EVERY
            assign(self)
        end
        for _, a in ipairs(self.enemies) do
            if foot(a) and not (a.aiming or a.thrust) then -- one who has set himself to strike stays put
                local px, py, calm = 0, 0, true
                local column, row = math.floor(a.x / CELL), math.floor(a.y / CELL)
                local mine = rank(a)
                for c = column - 1, column + 1 do
                    for r = row - 1, row + 1 do
                        local cell = self.grid[c * 4096 + r]
                        for i = 1, cell and #cell or 0 do
                            local b = cell[i]
                            if b ~= a then
                                local both = a.alerted and b.alerted
                                local least = both and SPACE or CALM
                                local dx, dy = a.x - b.x, a.y - b.y
                                local far = dx * dx + dy * dy
                                local theirs = rank(b)
                                -- The one whose turn it is does not give way to one who is waiting
                                if far < least * least and not (both and mine > theirs) then
                                    far = math.sqrt(far)
                                    if far < 0.1 then
                                        local turn = a.phase or 0
                                        dx, dy, far = math.cos(turn), math.sin(turn), 1
                                    end
                                    if both then
                                        calm = false
                                        local weight = (least - far) * (mine < theirs and 3 or 1.5) / far
                                        px, py = px + dx * weight, py + dy * weight
                                    else
                                        px, py = px + dx / far * PUSH_CALM, py + dy / far * PUSH_CALM
                                    end
                                end
                            end
                        end
                    end
                end
                local speed = math.sqrt(px * px + py * py)
                if speed > 1 then
                    local most = calm and PUSH_CALM or PUSH
                    local scale = math.min(1, most / speed) * dt
                    nudge(self, a, px * scale, py * scale)
                end
            end
        end
    end
end

return Crowd
