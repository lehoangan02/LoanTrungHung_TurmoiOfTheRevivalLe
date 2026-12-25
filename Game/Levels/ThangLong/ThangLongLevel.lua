-- Thăng Long, 1592. Your horseman can only ride in circles, like the hero of CatchaDiablos.
-- The crank makes the horse run round the ring. A whole lap catches everyone inside it.
-- The button swings the ring over to the other side of the horse, which is how you travel.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")

local Level = Kit.new(LevelEnum.ThangLong, "Thăng Long, 1592",
    "Crank to ride. A full circle catches the foot soldiers inside it. F swings the circle to your other side.")

Level.RADIUS = 30
Level.GOAL = 10
local FIELD = { left = 8, top = 52, right = 232, bottom = 232 } -- below the Cầu Dền gate

function Level:reset()
    self.hearts = 3
    self.center = { x = 120, y = 160 }
    self.angle = math.pi / 2 -- where on the ring the horse is
    self.lap = 0             -- radians ridden since the last catch or swing
    self.caught = 0
    self.flash = 0
    self.enemies = {}
    self.spawnIn = 0
    for _ = 1, 5 do self:spawn() end
end

function Level:horse()
    return self.center.x + math.cos(self.angle) * Level.RADIUS, self.center.y + math.sin(self.angle) * Level.RADIUS
end

function Level:spawn()
    local hx, hy = self:horse()
    local x, y
    repeat
        x = love.math.random(FIELD.left, FIELD.right)
        y = love.math.random(FIELD.top, FIELD.bottom)
    until Kit.distance(x, y, hx, hy) > 50
    local heading = love.math.random() * 2 * math.pi
    table.insert(self.enemies, { x = x, y = y, vx = math.cos(heading) * 10, vy = math.sin(heading) * 10 })
end

-- Move the ring to the other side of the horse, unless that would take it off the field
function Level:swing()
    local hx, hy = self:horse()
    local cx, cy = 2 * hx - self.center.x, 2 * hy - self.center.y
    if cx < FIELD.left or cx > FIELD.right or cy < FIELD.top or cy > FIELD.bottom then
        self:say("The wall is in the way", 1)
        return
    end
    self.center.x, self.center.y = cx, cy
    self.angle = self.angle + math.pi
    self.lap = 0
end

function Level:catch()
    local count = 0
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        if Kit.distance(enemy.x, enemy.y, self.center.x, self.center.y) < Level.RADIUS - 2 then
            table.remove(self.enemies, i)
            count = count + 1
        end
    end
    self.caught = self.caught + count
    self.flash = 0.4
    if count > 0 then require("Game.Audio.Sfx").play("star") end
    if self.caught >= Level.GOAL then self:win("The city is yours!") end
end

function Level:step(dt)
    if Kit.action() then self:swing() end

    local turn = InputManager.crankTurn
    self.angle = self.angle + turn
    self.lap = self.lap + turn
    if math.abs(self.lap) >= 2 * math.pi then
        self.lap = 0
        self:catch()
    end
    self.flash = math.max(0, self.flash - dt)

    local hx, hy = self:horse()
    for _, enemy in ipairs(self.enemies) do
        enemy.x, enemy.y = enemy.x + enemy.vx * dt, enemy.y + enemy.vy * dt
        if enemy.x < FIELD.left or enemy.x > FIELD.right then enemy.vx = -enemy.vx end
        if enemy.y < FIELD.top or enemy.y > FIELD.bottom then enemy.vy = -enemy.vy end
        enemy.x = math.max(FIELD.left, math.min(FIELD.right, enemy.x))
        enemy.y = math.max(FIELD.top, math.min(FIELD.bottom, enemy.y))
        -- Their spears hurt the horse
        if Kit.distance(enemy.x, enemy.y, hx, hy) < 7 and self:hurt("Unhorsed!") then
            enemy.vx, enemy.vy = -enemy.vx, -enemy.vy
        end
    end

    self.spawnIn = self.spawnIn - dt
    if #self.enemies < 6 and self.spawnIn <= 0 then
        self:spawn()
        self.spawnIn = 1.5
    end
end

local function soldier(x, y)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 4, y - 6, 8, 12)
    love.graphics.line(x + 4, y - 11, x + 4, y + 5)
    Kit.set(0x3d5c4a)
    love.graphics.rectangle("fill", x - 3, y - 1, 6, 6)
    Kit.set(0xd3b988)
    love.graphics.rectangle("fill", x - 2, y - 5, 4, 4)
end

function Level:paint()
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    -- Grass tufts of the Phấn Thượng field
    Kit.set(0x8a6f30)
    for i = 0, 40 do
        local x, y = (i * 67) % 236, 52 + (i * 41) % 180
        love.graphics.line(x, y, x + 2, y - 3, x + 4, y)
    end

    -- The earth wall and the Cầu Dền gate
    Kit.set(0x655545)
    love.graphics.rectangle("fill", 0, 22, 240, 24)
    Kit.set(0x000000)
    love.graphics.line(0, 46, 240, 46)
    love.graphics.rectangle("fill", 100, 14, 40, 32)
    Kit.set(0x9d4e3d)
    love.graphics.rectangle("fill", 102, 22, 36, 23)
    love.graphics.polygon("fill", 94, 22, 120, 6, 146, 22)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 112, 30, 16, 16, 7, 7)
    Kit.text("Cầu Dền", 190, 27, { size = 9, width = 80, color = { 1, 1, 1, 1 } })

    -- The ring, filling as the lap goes round
    love.graphics.setLineWidth(1)
    Kit.set(0x000000, 0.35)
    love.graphics.circle("line", self.center.x, self.center.y, Level.RADIUS)
    if self.flash > 0 then
        Kit.set(0xfdf197, self.flash * 2)
        love.graphics.circle("fill", self.center.x, self.center.y, Level.RADIUS)
    end
    if math.abs(self.lap) > 0.05 then
        local from = self.angle - self.lap
        Kit.set(0xf0c656)
        love.graphics.setLineWidth(3)
        love.graphics.arc("line", "open", self.center.x, self.center.y, Level.RADIUS,
            math.min(from, self.angle), math.max(from, self.angle), 40)
        love.graphics.setLineWidth(1)
    end

    for _, enemy in ipairs(self.enemies) do soldier(enemy.x, enemy.y) end

    local hx, hy = self:horse()
    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then
        local gallop = math.sin(self.angle * 8) * 2
        Kit.set(0x000000)
        love.graphics.ellipse("fill", hx, hy, 9, 6)
        love.graphics.line(hx - 5, hy + 3, hx - 7 + gallop, hy + 10)
        love.graphics.line(hx + 5, hy + 3, hx + 7 - gallop, hy + 10)
        Kit.set(0x655545)
        love.graphics.ellipse("fill", hx, hy, 8, 5)
        Kit.set(0x000000)
        love.graphics.rectangle("fill", hx - 4, hy - 12, 8, 10)
        Kit.set(0x9d4e3d)
        love.graphics.rectangle("fill", hx - 3, hy - 7, 6, 5)
        Kit.set(0xd3b988)
        love.graphics.rectangle("fill", hx - 2, hy - 11, 4, 4)
    end

    Kit.text("Caught " .. self.caught .. " / " .. Level.GOAL, 8, 2, { align = "left", width = 110, size = 11 })
end

return Level
