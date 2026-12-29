-- The stroke that ends a lap. The long đao sweeps once round the ring from where the horse closed it, and
-- each man falls as the blade reaches him, so the player sees the circle do the killing.
--   0.00  everything holds still for a moment (only if someone is hit)
--   0.07  the blade goes round, the cut deepening towards the middle
--   0.29  the last man is hit; the cut fades
local Ring = require("Game.Levels.ThangLong.Ring")

local Strike = {}
Strike.__index = Strike

Strike.HOLD = 0.07
Strike.SWEEP = 0.22
local FADE = 0.18
local TAIL = 2.1 -- radians of cut behind the blade
local FALL, LIE, VANISH = 0.32, 4, 1 -- a body's seconds falling, lying and fading

-- cx, cy: middle of the ring. from: the angle the horse stands at. way: 1 clockwise, -1 the other way.
function Strike.new(cx, cy, radius, from, way, victims)
    local self = setmetatable({ x = cx, y = cy, radius = radius, from = from, way = way, age = 0,
        hold = #victims > 0 and Strike.HOLD or 0, bodies = {}, hits = #victims }, Strike)
    for _, man in ipairs(victims) do
        local angle = math.atan2(man.y - cy, man.x - cx)
        local round = ((angle - from) * way) % (2 * math.pi) / (2 * math.pi)
        table.insert(self.bodies, { x = man.x, y = man.y, kind = man.kind, facing = man.facing, at = self:whenAt(round), age = 0,
            -- He is thrown the way the blade is going
            vx = -math.sin(angle) * way, vy = math.cos(angle) * way })
    end
    return self
end

-- A keg going up: a flash instead of a cut, and the men are thrown outwards
local BURST = 0.55
function Strike.blast(x, y, radius, victims)
    local self = Strike.new(x, y, radius, 0, 1, victims)
    self.burst, self.hold = true, 0
    for _, body in ipairs(self.bodies) do
        local far = math.max(1, math.sqrt((body.x - x) ^ 2 + (body.y - y) ^ 2))
        body.at, body.vx, body.vy = 0, (body.x - x) / far * 1.6, (body.y - y) / far * 1.6
    end
    return self
end

-- How far round the blade is (0 to 1) at a time into the sweep. It starts fast and slows.
local function ease(t) return 1 - (1 - t) ^ 2 end
function Strike:whenAt(round) return self.hold + Strike.SWEEP * (1 - math.sqrt(1 - round)) end

function Strike:progress()
    return ease(math.max(0, math.min(1, (self.age - self.hold) / Strike.SWEEP)))
end

function Strike:holding() return self.age < self.hold end
-- The blade's angle round the ring, for drawing the rider's own swing
function Strike:angle() return self.from + self.way * self:progress() * 2 * math.pi end
function Strike:swinging() return not self.burst and self.age < self.hold + Strike.SWEEP end

-- How far the ring lies from its middle towards a screen angle. A bent ring has a path (see Ring.lua), whose angles
-- are from the horse's side.
function Strike:reach(angle)
    if not self.path then return self.radius end
    return Ring.at(self.path, angle + math.pi)
end

-- Returns how many men the blade reached in this step
function Strike:update(dt)
    self.age = self.age + dt
    local hit = 0
    for i = #self.bodies, 1, -1 do
        local body = self.bodies[i]
        if self.age >= body.at then
            if not body.hit then
                body.hit = true
                hit = hit + 1
            end
            body.age = self.age - body.at
            if body.age > FALL + LIE + VANISH then table.remove(self.bodies, i) end
        end
    end
    return hit
end

function Strike:finished()
    return self.age > (self.burst and BURST or self.hold + Strike.SWEEP + FADE) and #self.bodies == 0
end

-- Bodies go under everything that moves; `soldier(x, y, man, lean, alpha)` draws one man
function Strike:drawBodies(soldier, set)
    for _, body in ipairs(self.bodies) do
        local t = math.min(1, body.age / FALL)
        local out = 1 - (1 - t) ^ 2
        local x, y = body.x + body.vx * 11 * out, body.y + body.vy * 11 * out - math.sin(t * math.pi) * 6
        local alpha = math.max(0, math.min(1, 1 - (body.age - FALL - LIE) / VANISH))
        soldier(x, y, body, (body.vx >= 0 and 1 or -1) * out * math.pi / 2, alpha)
        if t >= 1 and body.age < FALL + 0.3 then -- dust where he lands
            local puff = (body.age - FALL) / 0.3
            set(0xe8dcc0, 1 - puff)
            love.graphics.circle("fill", x - 5 - puff * 5, y + 4, 3 - puff * 2)
            love.graphics.circle("fill", x + 5 + puff * 5, y + 4, 3 - puff * 2)
        end
    end
end

function Strike:drawBurst(set)
    local t = self.age / BURST
    if t >= 1 then return end
    local out = 1 - (1 - t) ^ 3
    -- Smoke round the edge, then fire, then a white heart that is gone first
    for i = 0, 8 do
        local a = i * 2 * math.pi / 9
        local r = self.radius * 0.72 * out
        set(i % 2 == 0 and 0x4a443c or 0x6b6358, 0.85 * (1 - t))
        love.graphics.circle("fill", self.x + math.cos(a) * r, self.y + math.sin(a) * r, self.radius * 0.28)
    end
    set(0xd9772f, 1 - t)
    love.graphics.circle("fill", self.x, self.y, self.radius * 0.8 * out)
    set(0xf0c656, math.max(0, 1 - t * 1.5))
    love.graphics.circle("fill", self.x, self.y, self.radius * 0.55 * out)
    set(0xffffff, math.max(0, 1 - t * 4))
    love.graphics.circle("fill", self.x, self.y, self.radius)
end

function Strike:drawCut(set)
    if self.burst then return self:drawBurst(set) end
    if self:holding() then
        set(0xffffff)
        love.graphics.setLineWidth(3)
        local round = {}
        for i = 0, 64 do
            local angle = i * math.pi / 32
            local r = self:reach(angle)
            round[#round + 1] = self.x + math.cos(angle) * r
            round[#round + 1] = self.y + math.sin(angle) * r
        end
        love.graphics.line(round)
        love.graphics.setLineWidth(1)
        return
    end
    local over = self.age - self.hold - Strike.SWEEP
    if over > FADE then return end
    local round = self:progress() * 2 * math.pi
    local tail = math.max(0, round - TAIL)
    if over > 0 then tail = tail + (round - tail) * over / FADE end
    local alpha = (self.hits > 0 and 0.95 or 0.45) * (over > 0 and 1 - over / FADE or 1)
    local depth = self.hits > 0 and 0.8 or 0.25 -- an empty circle only cuts the air at its edge
    local PIECES = 20
    local function point(i, inner)
        local k = i / PIECES
        local angle = self.from + self.way * (tail + (round - tail) * k)
        local r = self:reach(angle) * (inner and 1 - depth * k * k or 1.04)
        return self.x + math.cos(angle) * r, self.y + math.sin(angle) * r
    end
    for i = 0, PIECES - 1 do
        local x1, y1 = point(i)
        local x2, y2 = point(i + 1)
        local x3, y3 = point(i + 1, true)
        local x4, y4 = point(i, true)
        set(i > PIECES - 4 and 0xffffff or 0xdfe6e4, alpha * (0.25 + 0.75 * i / PIECES))
        love.graphics.polygon("fill", x1, y1, x2, y2, x3, y3)
        love.graphics.polygon("fill", x1, y1, x3, y3, x4, y4)
    end
end

return Strike
