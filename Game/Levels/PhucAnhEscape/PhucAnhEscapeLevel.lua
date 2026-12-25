-- Hà Tiên, 1785. Nguyễn Văn Trị carries Nguyễn Ánh on his back with both arms, so only his legs are yours.
-- The legs move like Tiny Turnip's arms, turned upside down. The crank poses both of them at once, always
-- opposite each other, like pedals. A planted foot stays where it is, so the pose moves the hips round it.
-- A press plants the other foot, holding the button lets go, and then the hips fall (and keep any speed
-- they had). A foot only holds on mud, roots and logs. One dunking, or one bite on the bodies (the legs are
-- safe), goes back to the last flag.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.PhucAnhEscape, "Hà Tiên, 1785",
    "Crank to move the legs. F plants a foot, hold F to let go. Reach the boat.")

-- Each foot runs on its own circle beside and below the hips (measured from the game, see the design page)
Level.FOOT_X, Level.FOOT_Y, Level.FOOT_R = 16.5, 15, 18
-- Both thighs turn at one joint, HIP above the point the poses are measured from. A foot swings up close to that
-- point, and a joint nearly touching the foot would whip the knee round.
Level.THIGH, Level.SHIN, Level.HIP = 21, 23.5, 5
Level.GRAVITY = 600
Level.SEAT = 7        -- how far above solid ground the hips come to rest
Level.SINK = 12       -- how deep in a bank the hips can be and still come out on top
Level.LAG = 0.06      -- seconds the legs trail the crank
Level.LET_GO = 0.3    -- how long the button is held to lift off
Level.START = 3 * math.pi / 2 -- the crank angle of standing with the legs wide
Level.WATER = 208     -- hips below this go under
Level.GOAL_X = 1180

-- Where a foot holds: top left corner, size, kind. Mud and logs are also solid under the hips; roots are not.
-- `drift` slides a log `by` pixels each way every `period` seconds. `flag` is where the left foot starts
-- again once either foot has been planted on that bank.
Level.HOLDS = {
    { x = -10, y = 150, w = 112, h = 90, kind = "mud", flag = { x = 14, y = 156 } },
    { x = 140, y = 118, w = 30, h = 54, kind = "root" },
    { x = 188, y = 92, w = 30, h = 50, kind = "root" },
    { x = 240, y = 98, w = 36, h = 34, kind = "root" },
    { x = 300, y = 150, w = 92, h = 90, kind = "mud", flag = { x = 308, y = 156 } },
    { x = 430, y = 172, w = 34, h = 14, kind = "log", drift = { by = 20, period = 6 } },
    { x = 508, y = 172, w = 32, h = 14, kind = "log", drift = { by = 18, period = 4.5 } },
    { x = 576, y = 150, w = 96, h = 90, kind = "mud", flag = { x = 582, y = 156 } },
    { x = 708, y = 112, w = 28, h = 54, kind = "root" },
    { x = 750, y = 82, w = 28, h = 54, kind = "root" },
    { x = 796, y = 98, w = 36, h = 34, kind = "root" },
    { x = 858, y = 88, w = 34, h = 56, kind = "root" },
    { x = 900, y = 150, w = 96, h = 90, kind = "mud", flag = { x = 906, y = 156 } },
    { x = 1030, y = 176, w = 26, h = 14, kind = "log", drift = { by = 8, period = 3 } },
    { x = 1088, y = 170, w = 26, h = 14, kind = "log", drift = { by = 8, period = 3.6 } },
    { x = 1144, y = 150, w = 110, h = 90, kind = "mud" },
}

-- Crocodiles cruising at the surface between two points, and ones that leap after a warning of bubbles
local CRUISERS = { { from = 404, to = 564, speed = 26 } }
local LEAPERS = { { x = 1013, period = 3.4, offset = 0 } }
local LEAP_TIME, BUBBLE_TIME, LEAP_HEIGHT = 0.9, 0.9, 56

function Level:reset()
    self.holds = {}
    for _, hold in ipairs(Level.HOLDS) do
        table.insert(self.holds, { x = hold.x, y = hold.y, w = hold.w, h = hold.h, kind = hold.kind,
            flag = hold.flag, drift = hold.drift, home = hold.x })
    end
    self.checkpoint = Level.HOLDS[1].flag
    self.camera = 0
    self.falls = 0
    self:standAt(self.checkpoint)
    self:drift()
end

-- Where a foot is from the hips when the legs are posed at `angle`
function Level:offset(side, angle)
    local way = side == "L" and 1 or -1
    return way * (-Level.FOOT_X + Level.FOOT_R * math.sin(angle)), Level.FOOT_Y - way * Level.FOOT_R * math.cos(angle)
end

function Level:foot(side)
    local x, y = self:offset(side, self.arm)
    return self.body.x + x, self.body.y + y
end

function Level:hips()
    return self.body.x, self.body.y
end

-- Put the hips where the planted foot and the pose say they are
function Level:place()
    local x, y = self:offset(self.grip, self.arm)
    self.body = { x = self.anchor.x - x, y = self.anchor.y - y }
end

-- Plant `side` at a point, with the legs posed at `angle`
function Level:pose(side, x, y, angle)
    self.grip, self.anchor = side, { x = x, y = y }
    self.hold = self:holdAt(x, y)
    self.crank, self.arm = angle, angle
    self.vel = { x = 0, y = 0 }
    self:place()
end

function Level:standAt(point)
    self:pose("L", point.x, point.y, Level.START)
    self.plantedFor, self.missed, self.pressed = 1, 0, nil
end

function Level:holdAt(x, y)
    for _, hold in ipairs(self.holds) do
        if x >= hold.x - 3 and x <= hold.x + hold.w + 3 and y >= hold.y - 3 and y <= hold.y + hold.h + 3 then
            return hold
        end
    end
end

-- Plant a free foot, if it is over something. Nothing about the pose changes.
function Level:plant()
    local sides = self.grip == "L" and { "R" } or self.grip == "R" and { "L" } or { "L", "R" }
    for _, side in ipairs(sides) do
        local x, y = self:foot(side)
        local hold = self:holdAt(x, y)
        if hold then
            self.grip, self.anchor, self.hold = side, { x = x, y = y }, hold
            self.plantedFor = 0
            Sfx.play("step")
            if hold.flag and self.checkpoint ~= hold.flag then
                self.checkpoint = hold.flag
                if hold.flag ~= Level.HOLDS[1].flag then self:say("Flag reached", 1.2) end
            end
            if x >= Level.GOAL_X then self:win("Away by boat!") end
            return true
        end
    end
    self.missed = 0.3 -- nothing there: no harm done
    return false
end

function Level:letGo()
    -- Hips a little way into a bank come out on top of it
    local x, y = self.body.x, self.body.y
    for _, hold in ipairs(self.holds) do
        if hold.kind == "mud" and x > hold.x and x < hold.x + hold.w and y > hold.y - Level.SEAT
            and y <= hold.y + Level.SINK then
            self.body.y = hold.y - Level.SEAT
        end
    end
    self.grip, self.anchor, self.hold = nil, nil, nil
end

function Level:fall(why)
    self.falls = self.falls + 1
    Sfx.play("splash")
    self:shake(3)
    self:say(why, 1.6)
    self:standAt(self.checkpoint)
    self.safeFor = 1.2
end

-- Move the logs, and whoever stands or lies on one
function Level:drift()
    for _, hold in ipairs(self.holds) do
        if hold.drift then
            local x = hold.home + math.sin(self.time * 2 * math.pi / hold.drift.period) * hold.drift.by
            local moved = x - hold.x
            if hold == self.hold then self.anchor.x = self.anchor.x + moved end
            if hold == self.restingOn and not self.grip then self.body.x = self.body.x + moved end
            hold.x = x
        end
    end
end

-- The hips in the air: gravity, and mud or a log to come down on
function Level:drop(dt)
    local x, y = self.body.x, self.body.y
    self.vel.y = self.vel.y + Level.GRAVITY * dt
    local nx, ny = x + self.vel.x * dt, y + self.vel.y * dt
    self.restingOn = nil
    for _, hold in ipairs(self.holds) do
        if hold.kind ~= "root" then
            local top = hold.y - Level.SEAT
            if y <= top + 0.5 and ny >= top and nx > hold.x and nx < hold.x + hold.w then
                ny, self.vel.y = top, 0
                self.vel.x = self.vel.x * math.max(0, 1 - dt * 12)
                self.restingOn = hold
            elseif hold.kind == "mud" and y > hold.y and nx > hold.x and nx < hold.x + hold.w
                and (x <= hold.x or x >= hold.x + hold.w) then
                nx, self.vel.x = x, 0 -- the side of a bank
            end
        end
    end
    self.body = { x = nx, y = ny }
end

-- Turn the legs after the crank, and move the hips to match
function Level:swing(dt)
    self.crank = self.crank + InputManager.crankTurn
    local arm = self.arm + (self.crank - self.arm) * (1 - math.exp(-dt / Level.LAG))
    if not self.grip then
        self.arm = arm
        self:drop(dt)
        return
    end
    local before = self.body
    self.arm = arm
    self:place() -- a bank never stops the swing: the hips pass in front of it
    if dt > 0 then -- the speed to keep on letting go, averaged over a few frames
        local keep = math.exp(-dt / 0.05)
        self.vel.x = self.vel.x * keep + (self.body.x - before.x) / dt * (1 - keep)
        self.vel.y = self.vel.y * keep + (self.body.y - before.y) / dt * (1 - keep)
    end
end

-- Every crocodile out of the water or at its surface: x, y, which way it faces
function Level:crocs()
    local list = {}
    for _, croc in ipairs(CRUISERS) do
        local length = croc.to - croc.from
        local at = (self.time * croc.speed) % (length * 2)
        local way = at < length and 1 or -1
        table.insert(list, { x = croc.from + (at < length and at or length * 2 - at), y = Level.WATER - 16, way = way })
    end
    for _, croc in ipairs(LEAPERS) do
        local at = (self.time + croc.offset) % croc.period - (croc.period - LEAP_TIME)
        if at >= 0 then
            local up = math.sin(at / LEAP_TIME * math.pi)
            table.insert(list, { x = croc.x, y = Level.WATER + 6 - up * LEAP_HEIGHT, way = 1, leaping = true })
        end
    end
    return list
end

function Level:bitten()
    local hx, hy = self:hips()
    local parts = { { hx, hy }, { hx, hy - 14 } } -- the two bodies; a crocodile at a leg does nothing
    for _, croc in ipairs(self:crocs()) do
        local halfWidth, halfHeight = 18, 8
        if croc.leaping then halfWidth, halfHeight = 8, 18 end
        for _, part in ipairs(parts) do
            if math.abs(part[1] - croc.x) < halfWidth and math.abs(part[2] - croc.y) < halfHeight then return true end
        end
    end
    return false
end

-- A press plants; a press held on, with nothing to plant on, lets go
function Level:button(dt)
    if Kit.action() then
        self.pressed = not self:plant() and 0 or nil
    end
    local held = love.keyboard.isDown("f") or InputManager:isKnobButtonHeld()
    if not held then
        self.pressed = nil
    elseif self.pressed then
        self.pressed = self.pressed + dt
        if self.pressed >= Level.LET_GO then
            self:letGo()
            self.pressed = nil
        end
    end
end

function Level:step(dt)
    self:drift()
    self:swing(dt)

    self.plantedFor = self.plantedFor + dt
    self.missed = math.max(0, self.missed - dt)
    self:button(dt)

    if self.body.y > Level.WATER then
        self:fall("Under the water!")
    elseif self.safeFor <= 0 and self:bitten() then
        self:fall("A crocodile!")
    end

    local goal = math.max(0, math.min(Level.GOAL_X + 60 - 240, self.body.x - 100))
    self.camera = self.camera + (goal - self.camera) * math.min(1, dt * 4)
end

-- Drawing -------------------------------------------------------------------

local function box(hex, x, y, w, h, radius)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 1, y - 1, w + 2, h + 2, radius, radius)
    Kit.set(hex)
    love.graphics.rectangle("fill", x, y, w, h, radius, radius)
end

local function drawHold(hold)
    local x, y, w, h = math.floor(hold.x), hold.y, hold.w, hold.h
    if hold.kind == "mud" then
        box(0x655545, x, y, w, h, 5)
        Kit.set(0x8a6f30)
        for row = 0, math.floor(h / 12) - 1 do
            for col = 0, math.floor(w / 14) - 1 do
                love.graphics.circle("fill", x + 7 + col * 14 + (row % 2) * 6, y + 12 + row * 12, 2)
            end
        end
        box(0x7a8f4a, x, y, w, 5, 2)
    elseif hold.kind == "root" then
        -- Stilt roots down into the water, with a knotted part a foot holds on
        Kit.set(0x3b302e)
        love.graphics.setLineWidth(3)
        for i = -1, 1 do
            love.graphics.line(x + w / 2 + i * 3, y + h - 3, x + w / 2 + i * 12, Level.WATER + 12)
        end
        love.graphics.setLineWidth(1)
        box(0xa9774f, x, y, w, h, 7)
        Kit.set(0xd3b988)
        for row = 0, math.floor(h / 10) - 1 do
            love.graphics.arc("line", "open", x + w / 2 + (row % 2) * 4 - 2, y + 7 + row * 10, 4, 0.3, 2.8)
        end
    else
        box(0xb57c5e, x, y, w, h, h / 2)
        Kit.set(0xd3b988)
        love.graphics.circle("fill", x + w - h / 2, y + h / 2, h / 2 - 1)
        Kit.set(0x655545)
        love.graphics.circle("line", x + w - h / 2, y + h / 2, h / 4)
        love.graphics.line(x + 6, y + h / 2, x + w - h - 2, y + h / 2)
    end
end

local function drawCroc(croc)
    local x, y = croc.x, croc.y
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(croc.leaping and -math.pi / 2 or -croc.way * 0.3) -- else head up, tail in the water
    love.graphics.scale(croc.way, 1)
    Kit.set(0x000000)
    love.graphics.polygon("fill", -22, 0, -8, -7, 10, -7, 22, -3, 22, 5, -8, 7)
    Kit.set(0x3d5c4a)
    love.graphics.polygon("fill", -19, 0, -8, -5, 10, -5, 20, -2, 20, 3, -8, 5)
    Kit.set(0xfdf6e3)
    for i = 0, 3 do love.graphics.polygon("fill", 8 + i * 3, 1, 9.5 + i * 3, 4, 11 + i * 3, 1) end
    Kit.set(0xf0c656)
    love.graphics.circle("fill", 8, -6, 2)
    Kit.set(0x000000)
    love.graphics.circle("fill", 8, -6, 1)
    love.graphics.pop()
end

-- Where the knee is: the thigh and shin keep their lengths and the knee always bends outwards
function Level:knee(side)
    local way = side == "L" and 1 or -1
    local hx, hy = self.body.x, self.body.y - Level.HIP
    local fx, fy = self:foot(side)
    local dx, dy = fx - hx, fy - hy
    local reach = math.sqrt(dx * dx + dy * dy) -- 7.9 to 43.9 over a turn, always within what the leg can do
    local ux, uy = dx / reach, dy / reach
    local along = (Level.THIGH ^ 2 - Level.SHIN ^ 2 + reach ^ 2) / (2 * reach)
    local out = math.sqrt(Level.THIGH ^ 2 - along ^ 2)
    return hx + ux * along - uy * out * way, hy + uy * along + ux * out * way, hx, hy
end

-- Two bones with a joint at the hip and one at the knee
local function drawLeg(level, side, cloth)
    local kx, ky, hx, hy = level:knee(side)
    local fx, fy = level:foot(side)
    for _, pass in ipairs({ { 0x000000, 7 }, { cloth, 5 } }) do
        Kit.set(pass[1])
        love.graphics.setLineWidth(pass[2])
        love.graphics.line(hx, hy, kx, ky)
        love.graphics.line(kx, ky, fx, fy)
        love.graphics.circle("fill", hx, hy, pass[2] / 2)
        love.graphics.circle("fill", kx, ky, pass[2] / 2 + 0.5)
    end
    love.graphics.setLineWidth(1)
end

-- Nguyễn Văn Trị, upright whatever his legs do, with Nguyễn Ánh on his back: dark, worn, muddy clothes
local function drawMen(x, y)
    -- Nguyễn Ánh, behind
    box(0x314840, x - 13, y - 21, 9, 15, 3)
    box(0xd3b988, x - 11, y - 30, 8, 8, 3)
    box(0x000000, x - 11, y - 31, 8, 3, 1)
    Kit.set(0x314840) -- his leg round Trị's waist, and his arm over the shoulder
    love.graphics.setLineWidth(4)
    love.graphics.line(x - 8, y - 8, x + 4, y - 5)
    love.graphics.line(x - 7, y - 18, x + 3, y - 15)
    love.graphics.setLineWidth(1)
    -- Trị, leaning forward
    box(0x3b302e, x - 5, y - 17, 11, 17, 3)
    box(0xd3b988, x, y - 26, 9, 9, 3)
    box(0x9d4e3d, x, y - 26, 9, 3, 1) -- headband
    Kit.set(0x000000)
    love.graphics.points(x + 7, y - 21)
    -- Both arms reach back under the man he carries
    for _, pass in ipairs({ { 0x000000, 5 }, { 0xb57c5e, 3 } }) do
        Kit.set(pass[1])
        love.graphics.setLineWidth(pass[2])
        love.graphics.line(x + 3, y - 14, x + 2, y - 5, x - 9, y - 4)
    end
    love.graphics.setLineWidth(1)
end

function Level:paint()
    local camera = math.floor(self.camera)
    -- The night sky, the burning fleet's glow behind, and the far bank
    Kit.set(0x2b2f45)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    Kit.set(0x483b4f)
    love.graphics.rectangle("fill", 0, 96, 240, 60)
    local glow = 1 - math.min(1, camera / 500)
    Kit.set(0xd9452a, 0.5 * glow)
    love.graphics.ellipse("fill", 30 - camera * 0.1, 160, 90, 26 + math.sin(self.time * 5) * 2)
    Kit.set(0xf0c656, 0.4 * glow)
    love.graphics.ellipse("fill", 20 - camera * 0.1, 164, 40, 12)
    Kit.set(0x314840)
    for i = 0, 14 do
        local x = i * 34 - (camera * 0.3) % 34 - 34
        local tall = 12 + (i + math.floor(camera * 0.3 / 34)) * 7 % 17
        love.graphics.ellipse("fill", x, 172 - tall, 22, 14)
        love.graphics.rectangle("fill", x - 2, 172 - tall, 4, tall + 10)
    end
    love.graphics.rectangle("fill", 0, 172, 240, 68)

    love.graphics.push()
    love.graphics.translate(-camera, 0)

    for _, hold in ipairs(self.holds) do drawHold(hold) end

    -- Flags
    for _, hold in ipairs(self.holds) do
        if hold.flag and hold.flag ~= Level.HOLDS[1].flag then
            local x, y = hold.x + hold.w - 12, hold.y
            Kit.set(0x000000)
            love.graphics.rectangle("fill", x, y - 30, 2, 30)
            Kit.set(self.checkpoint.x >= hold.flag.x and 0xf0c656 or 0x8a8578)
            love.graphics.polygon("fill", x + 2, y - 30, x + 16, y - 25, x + 2, y - 20)
        end
    end

    -- The boat waiting at the far end
    local boat = Level.GOAL_X + 30
    box(0xb57c5e, boat, 180, 66, 14, 6)
    box(0x655545, boat + 30, 120, 3, 60, 1)
    Kit.set(0xcdc6b9)
    love.graphics.polygon("fill", boat + 34, 124, boat + 34, 172, boat + 60, 172)

    -- The men: far leg, bodies, near leg. The bodies lean with the pose.
    local hx, hy = self:hips()
    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then
        drawLeg(self, "L", 0x3b302e)
        love.graphics.push()
        love.graphics.translate(hx, hy)
        love.graphics.rotate(math.cos(self.arm) * 0.3)
        drawMen(0, 0)
        love.graphics.pop()
        drawLeg(self, "R", 0x655545)
    end
    -- A planted foot is a dark block; a free one is ringed, pale over a foothold and red over nothing
    for _, side in ipairs({ "L", "R" }) do
        local x, y = self:foot(side)
        if side == self.grip then
            box(0x3b302e, x - 4, y - 3, 8, 6, 2)
            if self.plantedFor < 0.25 then
                Kit.set(0xfdf6e3, 1 - self.plantedFor * 4)
                love.graphics.setLineWidth(3)
                love.graphics.circle("line", x, y, 6 + self.plantedFor * 40)
                love.graphics.setLineWidth(1)
            end
        else
            box(0xb57c5e, x - 4, y - 2, 8, 4, 2)
            Kit.set(self:holdAt(x, y) and self.missed <= 0 and 0xfdf197 or 0xd9452a)
            love.graphics.circle("line", x, y, self.missed > 0 and 9 or 7)
        end
    end

    -- Water in front, so what goes under is hidden
    Kit.set(0x3f6b62, 0.85)
    love.graphics.rectangle("fill", camera, Level.WATER, 240, 240 - Level.WATER)
    Kit.set(0x7fa88f)
    for i = 0, 20 do
        local x = camera + (i * 53 + math.floor(self.time * 8) - camera) % 240
        local y = Level.WATER + (i * 7) % 30
        love.graphics.line(x, y, x + 8, y)
    end
    for _, croc in ipairs(self:crocs()) do drawCroc(croc) end
    -- Bubbles where a crocodile is about to leap
    for _, croc in ipairs(LEAPERS) do
        local at = (self.time + croc.offset) % croc.period - (croc.period - LEAP_TIME - BUBBLE_TIME)
        if at >= 0 and at < BUBBLE_TIME then
            Kit.set(0xfdf6e3)
            for i = -2, 2 do
                love.graphics.circle("line", croc.x + i * 4, Level.WATER - (at * 20 + i * 3) % 9, 2)
            end
        end
    end
    love.graphics.pop()

    -- How far to go
    local done = math.max(0, math.min(1, (hx - 48) / (Level.GOAL_X - 48)))
    box(0x000000, 80, 8, 80, 4, 1)
    Kit.set(0xf0c656)
    love.graphics.rectangle("fill", 80, 8, 80 * done, 4)
end

return Level
