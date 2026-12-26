-- Thăng Long, 1592. Your horseman can only ride in circles, like the hero of CatchaDiablos.
-- Button up: the horse stands still and the crank swings the ring around it.
-- Button held: the ring stays put and the crank rides the horse along it, leaving a trail. Cranking back
-- unwinds the trail. A whole lap catches everyone inside the ring.
-- Aiming turns with the crank one for one, but a lap takes three crank turns, measured from video of the
-- real game. The camera holds still while riding and glides back to the horse on letting go.
-- The button is F (or W A S D, or a gamepad button). The knob push has no release, so it switches instead.
--
-- The level is one long corridor from the Cầu Dền gate on the left. Barricades that cannot be passed close it at
-- the top and bottom, with a row of bushes in front of each. The horse rides into the bushes, but the middle of
-- the ring cannot go past them. The Mạc hold behind stacks of crates, fall back to the next stack, then off the far
-- end. Crates stop the horse and shots, and a lap breaks the ones inside it.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")

local Level = Kit.new(LevelEnum.ThangLong, "Thăng Long, 1592",
    "Ride down the fleeing Mạc. Crank to aim, hold F and crank to ride. A full lap catches.")

Level.RADIUS = 38
Level.CRANK_PER_LAP = 3
-- The corridor is as tall as the screen and several screens long
local WIDTH = 860
local FIELD = { left = 40, top = 52, right = WIDTH - 10, bottom = 226 }
local SHOT_SPEED, AIM_TIME = 65, 0.9
local FLEE_SPEED, STARTLE_TIME = 30, 0.8
local BUSH_TOP, BUSH_BOTTOM = 70, 208 -- the middle of the ring stays between the two rows
-- Each stack of crates: where it stands, the side the Mạc run past it, and where they stop behind it
local COVER = { { x = 250, lane = 100, behind = 178 }, { x = 450, lane = 180, behind = 100 },
    { x = 650, lane = 110, behind = 178 } }
-- The groups behind each stack: x, y, and true for a gunner
local GROUPS = {
    { { 285, 164 }, { 300, 188 }, { 282, 204 }, { 322, 176, true } },
    { { 485, 76 }, { 502, 100 }, { 484, 120 }, { 524, 90, true } },
    { { 684, 166 }, { 702, 196 }, { 690, 90 }, { 724, 180, true } },
}
local CRATES = { { 172, 130 }, { 172, 146 },
    { 256, 156 }, { 256, 172 }, { 256, 188 }, { 256, 204 },
    { 456, 76 }, { 456, 92 }, { 456, 108 }, { 456, 124 },
    { 656, 156 }, { 656, 172 }, { 656, 188 }, { 656, 204 } }

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function isHeld()
    if love.keyboard.isDown("f", "w", "a", "s", "d") then return true end
    local pad = love.joystick.getJoysticks()[1]
    return pad ~= nil and pad:isGamepad() and pad:isGamepadDown("a", "b", "x", "y")
end

local function inside(rects, x, y, margin)
    for i, r in ipairs(rects) do
        if x > r.x - margin and x < r.x + r.w + margin and y > r.y - margin and y < r.y + r.h + margin then
            return i
        end
    end
end

-- Whether a crate stands between two points
local function hidden(crates, x1, y1, x2, y2)
    local steps = math.max(1, math.ceil(Kit.distance(x1, y1, x2, y2) / 3))
    for i = 0, steps do
        if inside(crates, x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps, 0) then return true end
    end
    return false
end

function Level:reset()
    self.hearts = 3
    self.x, self.y = 70, 135
    self.aim = 0 -- the direction from the horse to the middle of the ring
    self.riding = false
    self.knobHeld = false
    self.lap = 0 -- radians ridden from where the trail starts
    self.caught, self.fled = 0, 0
    self.enemies, self.shots, self.flashes, self.crates = {}, {}, {}, {}
    for _, at in ipairs(CRATES) do table.insert(self.crates, { x = at[1] - 7, y = at[2] - 7, w = 14, h = 14 }) end
    for group, soldiers in ipairs(GROUPS) do
        for _, at in ipairs(soldiers) do
            table.insert(self.enemies, { x = at[1], y = at[2], group = group, gun = at[3],
                reload = 2 + love.math.random() * 3 })
        end
    end
    self.camera = nil
    self:follow(1)
end

function Level:center()
    return self.x + math.cos(self.aim) * Level.RADIUS, self.y + math.sin(self.aim) * Level.RADIUS
end

-- Whether the middle of the ring would be past a row of bushes
function Level:blocked(aim)
    local y = self.y + math.sin(aim) * Level.RADIUS
    return y < BUSH_TOP or y > BUSH_BOTTOM
end

-- Swing the ring `turn` radians round the horse. It stops at the bushes.
function Level:swing(turn)
    local steps = math.ceil(math.abs(turn) / 0.05)
    for _ = 1, steps do
        local aim = self.aim + turn / steps
        if self:blocked(aim) then return end
        self.aim = aim
    end
end

function Level:catch()
    local cx, cy = self:center()
    local count = 0
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        if Kit.distance(enemy.x, enemy.y, cx, cy) < Level.RADIUS - 2 then
            table.remove(self.enemies, i)
            count = count + 1
        end
    end
    self.caught = self.caught + count
    for i = #self.crates, 1, -1 do
        local crate = self.crates[i]
        if Kit.distance(crate.x + 7, crate.y + 7, cx, cy) < Level.RADIUS - 2 then table.remove(self.crates, i) end
    end
    table.insert(self.flashes, { x = cx, y = cy, age = 0, count = count })
    if count > 0 then require("Game.Audio.Sfx").play("star") end
end

-- Ride `turn` radians round the ring. The barricades and crates stop the horse.
function Level:ride(turn)
    local cx, cy = self:center()
    -- In small steps, so a fast turn cannot cut through the wall
    local steps = math.ceil(math.abs(turn) / 0.1)
    for _ = 1, steps do
        local aim = self.aim + turn / steps
        local x, y = cx - math.cos(aim) * Level.RADIUS, cy - math.sin(aim) * Level.RADIUS
        if x < FIELD.left or x > FIELD.right or y < FIELD.top or y > FIELD.bottom then return end
        if inside(self.crates, x, y, 4) then return end
        self.x, self.y, self.aim = x, y, aim
        self.lap = self.lap + turn / steps
        if math.abs(self.lap) >= 2 * math.pi then
            self.lap = self.lap - (self.lap > 0 and 2 or -2) * math.pi
            self:catch()
        end
    end
end

function Level:follow(amount)
    -- More of the screen lies ahead of the horse than behind it
    local x = clamp(self.x - 90, 0, WIDTH - 240)
    self.camera = self.camera or { x = x }
    self.camera.x = self.camera.x + (x - self.camera.x) * amount
end

function Level:step(dt)
    if InputManager:isEventKY040ButtonPressed() then self.knobHeld = not self.knobHeld end
    local riding = self.knobHeld or isHeld()
    if riding ~= self.riding then
        self.riding = riding
        self.lap = 0 -- letting go rubs the trail out; holding starts a new one here
    end

    local turn = InputManager.crankTurn
    if riding then
        -- J and K stand in for a fast crank, so they are not geared down
        local keys = (love.keyboard.isDown("k") and 1 or 0) - (love.keyboard.isDown("j") and 1 or 0)
        local keyTurn = keys * math.pi * dt
        self:ride((turn - keyTurn) / Level.CRANK_PER_LAP + keyTurn)
    else
        self:swing(turn)
        self:follow(math.min(1, dt * 10))
    end

    for group in ipairs(GROUPS) do self:startle(group) end
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        self:moveSoldier(enemy, dt)
        if enemy.x > WIDTH then
            table.remove(self.enemies, i)
            self.fled = self.fled + 1
        end
    end

    for i = #self.shots, 1, -1 do
        local shot = self.shots[i]
        shot.x, shot.y = shot.x + shot.vx * dt, shot.y + shot.vy * dt
        if Kit.distance(shot.x, shot.y, self.x, self.y) < 7 and self:hurt("Unhorsed!") then
            table.remove(self.shots, i)
        elseif shot.x < 0 or shot.x > WIDTH or shot.y < 46 or shot.y > 232
            or inside(self.crates, shot.x, shot.y, 0) then
            table.remove(self.shots, i)
        end
    end

    for i = #self.flashes, 1, -1 do
        self.flashes[i].age = self.flashes[i].age + dt
        if self.flashes[i].age > 0.6 then table.remove(self.flashes, i) end
    end

    if #self.enemies == 0 then self:win("They are gone!") end
end

-- A group breaks when the horse gets past its crates or comes close, and falls back to the next stack
function Level:startle(group)
    local near = self.x > COVER[group].x + 16
    for _, enemy in ipairs(self.enemies) do
        if enemy.group == group and not enemy.path and Kit.distance(enemy.x, enemy.y, self.x, self.y) < 50 then
            near = true
        end
    end
    if not near then return end
    for i, enemy in ipairs(self.enemies) do
        if enemy.group == group and not enemy.path then
            local offset = (i % 5 - 2) * 8
            local after = COVER[group + 1]
            if after then
                enemy.group = group + 1
                enemy.path = {
                    { x = after.x - 14, y = after.lane + offset }, { x = after.x + 20, y = after.lane + offset },
                    { x = after.x + 44 + offset, y = after.behind + offset },
                }
            else
                enemy.group = nil
                enemy.path = { { x = WIDTH + 20, y = clamp(enemy.y, 80, 200) } }
            end
            enemy.startled, enemy.aiming = STARTLE_TIME, nil
        end
    end
end

function Level:moveSoldier(enemy, dt)
    if enemy.path then
        enemy.startled = enemy.startled - dt
        if enemy.startled > 0 then return end
        local to = enemy.path[1]
        local far = Kit.distance(enemy.x, enemy.y, to.x, to.y)
        local step = FLEE_SPEED * dt
        if far <= step then
            enemy.x, enemy.y = to.x, to.y
            table.remove(enemy.path, 1)
            if #enemy.path == 0 then enemy.path = nil end
        else
            enemy.x, enemy.y = enemy.x + (to.x - enemy.x) / far * step, enemy.y + (to.y - enemy.y) / far * step
        end
    elseif enemy.aiming then
        -- A gunner fires at where the horse was when they took aim
        enemy.aiming = enemy.aiming - dt
        if enemy.aiming <= 0 then
            local heading = enemy.heading
            table.insert(self.shots, { x = enemy.x, y = enemy.y,
                vx = math.cos(heading) * SHOT_SPEED, vy = math.sin(heading) * SHOT_SPEED })
            require("Game.Audio.Sfx").play("thud")
            enemy.aiming, enemy.reload = nil, 4 + love.math.random() * 3
        end
    elseif enemy.gun then
        enemy.reload = enemy.reload - dt
        if enemy.reload <= 0 and Kit.distance(enemy.x, enemy.y, self.x, self.y) < 150
            and not hidden(self.crates, enemy.x, enemy.y, self.x, self.y) then
            enemy.aiming = AIM_TIME
            enemy.heading = math.atan2(self.y - enemy.y, self.x - enemy.x)
        end
    end
    -- Their spears hurt the horse
    if Kit.distance(enemy.x, enemy.y, self.x, self.y) < 8 then self:hurt("Unhorsed!") end
end

local function soldier(enemy)
    local x, y = enemy.x, enemy.y
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 4, y - 6, 8, 12)
    if enemy.gun then
        love.graphics.setLineWidth(2)
        local heading = enemy.aiming and enemy.heading or -math.pi / 4
        love.graphics.line(x, y, x + math.cos(heading) * 10, y + math.sin(heading) * 10)
        love.graphics.setLineWidth(1)
    else
        love.graphics.line(x + 4, y - 11, x + 4, y + 5)
    end
    Kit.set(enemy.gun and 0x9d4e3d or 0x3d5c4a)
    love.graphics.rectangle("fill", x - 3, y - 1, 6, 6)
    Kit.set(0xd3b988)
    love.graphics.rectangle("fill", x - 2, y - 5, 4, 4)
    if enemy.aiming then
        Kit.text("!", x, y - 22, { size = 13, width = 20, color = Kit.color(0x9d4e3d) })
    end
end

function Level:horse()
    local x, y = self.x, self.y
    local cx = self:center()
    local facing = cx > x and 1 or -1
    local gallop = self.riding and math.sin(self.aim * 8) * 2 or 0
    Kit.set(0x000000)
    love.graphics.ellipse("fill", x, y, 9, 6)
    love.graphics.circle("fill", x + 9 * facing, y - 4, 3)
    love.graphics.line(x - 5, y + 3, x - 6 + gallop, y + 10)
    love.graphics.line(x + 5, y + 3, x + 6 - gallop, y + 10)
    Kit.set(0x655545)
    love.graphics.ellipse("fill", x, y, 8, 5)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 4, y - 12, 8, 10)
    Kit.set(0x9d4e3d)
    love.graphics.rectangle("fill", x - 3, y - 7, 6, 5)
    Kit.set(0xd3b988)
    love.graphics.rectangle("fill", x - 2, y - 11, 4, 4)
end

function Level:ring()
    local cx, cy = self:center()
    love.graphics.setLineWidth(1)
    if not self.riding then
        Kit.set(0x000000, 0.6)
        love.graphics.circle("line", cx, cy, Level.RADIUS, 64)
        return
    end
    Kit.set(0x655545, 0.3)
    love.graphics.circle("fill", cx, cy, Level.RADIUS, 64)
    Kit.set(0x000000, 0.6)
    love.graphics.circle("line", cx, cy, 3)

    -- The trail, from where the button went down to the horse
    local at = self.aim + math.pi
    local from = at - self.lap
    local sx, sy = cx + math.cos(from) * Level.RADIUS, cy + math.sin(from) * Level.RADIUS
    if math.abs(self.lap) > 0.05 then
        Kit.set(0xfdf6e3)
        love.graphics.setLineWidth(4)
        love.graphics.arc("line", "open", cx, cy, Level.RADIUS, math.min(from, at), math.max(from, at), 48)
        love.graphics.setLineWidth(1)
    end
    Kit.set(0xf0c656)
    love.graphics.polygon("fill", sx, sy - 5, sx + 2, sy, sx, sy + 5, sx - 2, sy)
    love.graphics.polygon("fill", sx - 5, sy, sx, sy - 2, sx + 5, sy, sx, sy + 2)
end

-- A row of bushes along the corridor
local function bushes(y)
    for x = 40, WIDTH, 11 do
        local sway = (x % 3 - 1) * 2
        Kit.set(0x000000)
        love.graphics.circle("fill", x, y + sway, 7)
        Kit.set(0x3d5c4a)
        love.graphics.circle("fill", x, y + sway, 6)
        Kit.set(0x6f8f57)
        love.graphics.circle("fill", x - 2, y + sway - 2, 2)
    end
end

-- A barricade of sharpened stakes along one edge of the map
local function barricade(y, height)
    Kit.set(0x655545)
    love.graphics.rectangle("fill", 0, y, WIDTH, height)
    for x = 0, WIDTH, 10 do
        Kit.set(0x000000)
        love.graphics.polygon("fill", x, y + height, x, y + 3, x + 5, y - 2, x + 10, y + 3, x + 10, y + height)
        Kit.set(0x8a7a66)
        love.graphics.polygon("fill", x + 1, y + height, x + 1, y + 4, x + 5, y, x + 9, y + 4, x + 9, y + height)
    end
end

local function crate(r)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", r.x, r.y, r.w, r.h)
    Kit.set(0xb0803c)
    love.graphics.rectangle("fill", r.x + 1, r.y + 1, r.w - 2, r.h - 2)
    Kit.set(0x655545)
    love.graphics.line(r.x + 2, r.y + 2, r.x + r.w - 2, r.y + r.h - 2)
    love.graphics.line(r.x + r.w - 2, r.y + 2, r.x + 2, r.y + r.h - 2)
end

function Level:paint()
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 0, 0, 240, 240)

    local camera = self.camera
    love.graphics.push()
    love.graphics.translate(-math.floor(camera.x), 0)

    -- Grass tufts of the Phấn Thượng field
    Kit.set(0x8a6f30)
    for i = 0, 140 do
        local x, y = (i * 67) % (WIDTH - 4), 56 + (i * 41) % 170
        love.graphics.line(x, y, x + 2, y - 3, x + 4, y)
    end

    -- The barricades that close the corridor
    barricade(26, 20)
    barricade(232, 8)

    -- Cửa Cầu Dền, the gate in the earth wall at the left end: a way through with both doors swung open and a
    -- tiled roof over it
    Kit.set(0x655545)
    love.graphics.rectangle("fill", 0, 46, 32, 186)
    Kit.set(0x000000)
    love.graphics.line(32, 46, 32, 232)
    Kit.set(0x3a2c20)
    love.graphics.rectangle("fill", 0, 112, 33, 48) -- the way through
    for _, y in ipairs({ 106, 160 }) do -- the doors
        Kit.set(0x000000)
        love.graphics.rectangle("fill", 30, y, 24, 6)
        Kit.set(0xb0803c)
        love.graphics.rectangle("fill", 31, y + 1, 22, 4)
    end
    for _, y in ipairs({ 100, 160 }) do -- the pillars
        Kit.set(0x000000)
        love.graphics.rectangle("fill", 20, y, 14, 12)
        Kit.set(0x8a7a66)
        love.graphics.rectangle("fill", 21, y + 1, 12, 10)
    end
    Kit.set(0x000000)
    love.graphics.polygon("fill", -2, 82, 34, 82, 48, 96, 52, 93, 49, 102, -2, 102)
    Kit.set(0x9d4e3d)
    love.graphics.polygon("fill", 0, 84, 33, 84, 46, 99, 0, 99)
    Kit.set(0x000000, 0.5)
    for x = 5, 35, 6 do love.graphics.line(x, 85, x + 3, 98) end

    -- Its name, on a board over the gate
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 2, 66, 66, 14, 2, 2)
    Kit.text("Cửa Cầu Dền", 35, 66, { size = 9, width = 66, color = { 1, 1, 1, 1 } })

    bushes(BUSH_TOP - 12)
    bushes(BUSH_BOTTOM + 12)
    for _, r in ipairs(self.crates) do crate(r) end

    self:ring()

    for _, flash in ipairs(self.flashes) do
        Kit.set(0xfdf197, 1 - flash.age / 0.6)
        love.graphics.circle("fill", flash.x, flash.y, Level.RADIUS, 64)
        if flash.count > 0 then Kit.text("Catch!", flash.x, flash.y - 8, { size = 13, width = 80 }) end
    end

    for _, enemy in ipairs(self.enemies) do soldier(enemy) end

    for _, shot in ipairs(self.shots) do
        Kit.set(0x000000, 0.4)
        love.graphics.line(shot.x - shot.vx * 0.12, shot.y - shot.vy * 0.12, shot.x, shot.y)
        Kit.set(0x000000)
        love.graphics.circle("fill", shot.x, shot.y, 3)
    end

    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then self:horse() end

    love.graphics.pop()

    -- An arrow on, when every soldier left is further down the corridor
    local ahead = #self.enemies > 0
    for _, enemy in ipairs(self.enemies) do
        if enemy.x - camera.x <= 240 then ahead = false end
    end
    if ahead and math.floor(self.time * 2) % 2 == 0 then
        Kit.set(0x000000)
        love.graphics.polygon("fill", 222, 130, 234, 138, 222, 146)
    end

    Kit.text("Mạc left " .. #self.enemies, 8, 2, { align = "left", width = 110, size = 11 })
end

return Level
