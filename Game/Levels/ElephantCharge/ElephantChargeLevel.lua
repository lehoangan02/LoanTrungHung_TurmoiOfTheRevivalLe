-- Quang Trung on an elephant, charging for the Qing fort. The elephant stays on the left and the world
-- scrolls. Up and down change lanes. The button slows time to aim: the crank turns the aim, up and down
-- choose the weapon, and the button again looses it. Enemies flash a warning, then charge straight on.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.ElephantCharge, "Elephant Charge",
    "Up and down to change lanes. F slows time: crank to aim, up and down for the weapon, F to strike.")

local LANES = { 110, 150, 190 }
local ELEPHANT_X = 42
-- The elephant is slower than a man on foot, and much slower than a horse
local ELEPHANT_SPEED, INFANTRY_SPEED, HORSE_SPEED = 26, 42, 115
Level.LENGTH = 1500 -- pixels to the fort: a little under a minute
Level.WEAPONS = { "Fireball", "Spear", "Scream" }
local WARNING = 0.9
local FOCUS_SECONDS = 3

-- When (in pixels travelled) each wave comes: { at, kind, lane }
local WAVES = {
    { 60, "foot", 2 }, { 160, "foot", 1 }, { 180, "foot", 3 }, { 280, "block", 2 }, { 340, "horse", 1 },
    { 430, "foot", 2 }, { 450, "foot", 3 }, { 540, "horse", 3 }, { 600, "block", 1 }, { 640, "horse", 2 },
    { 760, "foot", 1 }, { 770, "foot", 2 }, { 780, "foot", 3 }, { 900, "block", 3 }, { 940, "horse", 1 },
    { 960, "horse", 2 }, { 1080, "block", 2 }, { 1140, "foot", 1 }, { 1150, "horse", 3 }, { 1250, "horse", 2 },
    { 1270, "foot", 1 }, { 1280, "foot", 3 }, { 1360, "horse", 1 },
}

function Level:reset()
    self.hearts = 4
    self.lane = 2
    self.y = LANES[2]
    self.travelled = 0
    self.nextWave = 1
    self.enemies, self.shots = {}, {}
    self.aiming = false
    self.aim = 0
    self.weapon = 1
    self.focus = 1     -- how much slow time is left, 0 to 1
    self.screamCooldown = 0
    self.screamRing = nil
end

function Level:spawn(kind, lane)
    local x = kind == "block" and 260 or 228
    table.insert(self.enemies, {
        kind = kind, lane = lane, x = x, y = LANES[lane], warn = kind == "block" and 0 or WARNING,
        health = kind == "horse" and 2 or 1, fear = 0,
    })
end

-- The scream frightens horses a lot and men on foot only a little
function Level:scream()
    if self.screamCooldown > 0 then
        self:say("The elephant has no breath yet", 1)
        return false
    end
    self.screamCooldown = 6
    self.screamRing = 0
    for _, enemy in ipairs(self.enemies) do
        if enemy.kind == "horse" then enemy.fear = 3
        elseif enemy.kind == "foot" then enemy.fear = 0.6 end
    end
    Sfx.play("roar")
    self:shake(2)
    return true
end

function Level:strike()
    local weapon = Level.WEAPONS[self.weapon]
    if weapon == "Scream" then
        self:scream()
        return
    end
    local speed = weapon == "Spear" and 320 or 190
    table.insert(self.shots, {
        kind = weapon, x = ELEPHANT_X + 8, y = self.y - 20,
        vx = math.cos(self.aim) * speed, vy = math.sin(self.aim) * speed,
    })
    Sfx.play("thud")
end

local function destroy(self, index)
    table.remove(self.enemies, index)
end

function Level:updateShots(dt)
    for i = #self.shots, 1, -1 do
        local shot = self.shots[i]
        shot.x, shot.y = shot.x + shot.vx * dt, shot.y + shot.vy * dt
        local gone = shot.x > 245 or shot.x < -5 or shot.y < 20 or shot.y > 240
        for j = #self.enemies, 1, -1 do
            local enemy = self.enemies[j]
            if not gone and Kit.distance(shot.x, shot.y, enemy.x, enemy.y - 8) < 14 then
                gone = true
                if shot.kind == "Fireball" then
                    -- A fireball bursts over everyone close by, barricades too
                    for k = #self.enemies, 1, -1 do
                        if Kit.distance(shot.x, shot.y, self.enemies[k].x, self.enemies[k].y - 8) < 32 then destroy(self, k) end
                    end
                    self:shake(2)
                    Sfx.play("boom")
                    break
                elseif enemy.kind ~= "block" then
                    enemy.health = enemy.health - 1
                    if enemy.health <= 0 then destroy(self, j) end
                end
            end
        end
        if gone then table.remove(self.shots, i) end
    end
end

function Level:step(dt)
    if Kit.action() then
        if self.aiming then
            self:strike()
            self.aiming = false
        elseif self.focus > 0.2 then
            self.aiming = true
        end
    end

    local up = InputManager:isEventUpKeyPressed()
    local down = InputManager:isEventDownKeyPressed()
    local slow = 1
    if self.aiming then
        self.aim = math.max(-1.2, math.min(1.2, self.aim + InputManager.crankTurn))
        if up then self.weapon = (self.weapon - 2) % #Level.WEAPONS + 1 end
        if down then self.weapon = self.weapon % #Level.WEAPONS + 1 end
        self.focus = self.focus - dt / FOCUS_SECONDS
        if self.focus <= 0 then
            self.focus, self.aiming = 0, false
        end
        slow = 0.25
    else
        if up then self.lane = math.max(1, self.lane - 1) end
        if down then self.lane = math.min(#LANES, self.lane + 1) end
        self.focus = math.min(1, self.focus + dt / 8)
    end

    local world = dt * slow
    self.y = self.y + (LANES[self.lane] - self.y) * math.min(1, world * 8)
    self.travelled = self.travelled + ELEPHANT_SPEED * world
    self.screamCooldown = math.max(0, self.screamCooldown - world)
    if self.screamRing then
        self.screamRing = self.screamRing + dt
        if self.screamRing > 0.6 then self.screamRing = nil end
    end

    while WAVES[self.nextWave] and self.travelled >= WAVES[self.nextWave][1] do
        self:spawn(WAVES[self.nextWave][2], WAVES[self.nextWave][3])
        self.nextWave = self.nextWave + 1
    end

    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        enemy.fear = math.max(0, enemy.fear - world)
        if enemy.warn > 0 then
            enemy.warn = enemy.warn - world
        else
            local speed = ELEPHANT_SPEED
            if enemy.kind == "foot" then speed = speed + (enemy.fear > 0 and 0 or INFANTRY_SPEED) end
            if enemy.kind == "horse" then speed = enemy.fear > 0 and -HORSE_SPEED or HORSE_SPEED + ELEPHANT_SPEED end
            enemy.x = enemy.x - speed * world
        end
        if enemy.x < -20 or enemy.x > 300 then
            destroy(self, i)
        elseif math.abs(enemy.x - ELEPHANT_X) < 20 and math.abs(enemy.y - self.y) < 18 then
            destroy(self, i)
            self:hurt("The elephant has fallen")
        end
    end

    self:updateShots(world)
    if self.travelled >= Level.LENGTH then self:win("At the fort!") end
end

local function footman(x, y, frightened)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 5, y - 20, 10, 20)
    love.graphics.line(x - 12, y - 12, x + 4, y - 14)
    Kit.set(0x5a6e89)
    love.graphics.rectangle("fill", x - 4, y - 12, 8, 8)
    Kit.set(0xd3b988)
    love.graphics.rectangle("fill", x - 3, y - 18, 6, 5)
    Kit.set(0xf0c656)
    love.graphics.polygon("fill", x - 6, y - 18, x, y - 24, x + 6, y - 18)
    if frightened then Kit.text("!", x, y - 38, { size = 11, width = 20 }) end
end

local function horseman(x, y, way, frightened)
    Kit.set(0x000000)
    love.graphics.ellipse("fill", x, y - 11, 14, 8)
    love.graphics.rectangle("fill", x - way * 16 - 3, y - 22, 6, 10)
    for i = -1, 1, 2 do love.graphics.line(x + i * 8, y - 6, x + i * 12, y) end
    Kit.set(0x655545)
    love.graphics.ellipse("fill", x, y - 11, 12, 6)
    footman(x + 1, y - 12, frightened)
end

function Level:paint()
    Kit.set(0xc9b8c4)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    Kit.set(0x8ea38a)
    for i = 0, 5 do
        love.graphics.ellipse("fill", (i * 66 - self.travelled * 0.2) % 330 - 40, 92, 52, 30)
    end
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 0, 88, 240, 152)
    Kit.set(0x8a6f30)
    for i = 0, 40 do
        local x = (i * 37 - self.travelled) % 260 - 10
        love.graphics.rectangle("fill", x, 100 + (i * 29) % 130, 5, 2)
    end

    -- The fort comes into sight at the end
    local fort = ELEPHANT_X + (Level.LENGTH - self.travelled) + 40
    if fort < 260 then
        Kit.set(0x000000)
        love.graphics.rectangle("fill", fort, 68, 90, 150)
        Kit.set(0x655545)
        love.graphics.rectangle("fill", fort + 2, 70, 86, 146)
        Kit.set(0x000000)
        for i = 0, 6 do love.graphics.polygon("fill", fort, 80 + i * 22, fort - 9, 86 + i * 22, fort, 92 + i * 22) end
    end

    -- Aim
    if self.aiming then
        Kit.set(0x000000, 0.25)
        love.graphics.rectangle("fill", 0, 0, 240, 240)
        Kit.set(0xfdf197)
        for i = 1, 10 do
            love.graphics.circle("fill", ELEPHANT_X + 8 + math.cos(self.aim) * i * 14,
                self.y - 20 + math.sin(self.aim) * i * 14, 1.5)
        end
    end

    for _, enemy in ipairs(self.enemies) do
        if enemy.warn > 0 then
            if math.floor(self.time * 8) % 2 == 0 then
                Kit.set(0xd9452a, 0.55)
                love.graphics.rectangle("fill", 0, enemy.y - 10, 240, 4)
                love.graphics.draw(Kit.image("Resources/Images/shared/ExitArrow.png"), 226, enemy.y - 8, math.pi / 2, 1, 1, 7, 8)
            end
        elseif enemy.kind == "foot" then
            footman(enemy.x, enemy.y, enemy.fear > 0)
        elseif enemy.kind == "horse" then
            horseman(enemy.x, enemy.y, enemy.fear > 0 and -1 or 1, enemy.fear > 0)
        else
            Kit.set(0x000000)
            love.graphics.setLineWidth(5)
            for i = -1, 1 do love.graphics.line(enemy.x + i * 8 - 7, enemy.y, enemy.x + i * 8 + 7, enemy.y - 24) end
            love.graphics.setLineWidth(3)
            Kit.set(0xb57c5e)
            for i = -1, 1 do love.graphics.line(enemy.x + i * 8 - 7, enemy.y, enemy.x + i * 8 + 7, enemy.y - 24) end
            love.graphics.setLineWidth(1)
        end
    end

    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then
        local frame = math.floor(self.travelled / 8) % 4
        local image = Kit.image("Resources/Images/shared/WarElephant.png")
        local quad = love.graphics.newQuad(frame * 52, 0, 52, 40, image:getDimensions())
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(image, quad, ELEPHANT_X, self.y, 0, 1.4, 1.4, 26, 38)
    end

    for _, shot in ipairs(self.shots) do
        if shot.kind == "Fireball" then
            Kit.set(0xd98c46)
            love.graphics.circle("fill", shot.x, shot.y, 5)
            Kit.set(0xfdf197)
            love.graphics.circle("fill", shot.x, shot.y, 2.5)
        else
            Kit.set(0x000000)
            love.graphics.setLineWidth(2)
            love.graphics.line(shot.x, shot.y, shot.x - shot.vx * 0.04, shot.y - shot.vy * 0.04)
            love.graphics.setLineWidth(1)
        end
    end
    if self.screamRing then
        Kit.set(0xffffff, 1 - self.screamRing / 0.6)
        love.graphics.circle("line", ELEPHANT_X, self.y - 20, 20 + self.screamRing * 260)
    end

    -- Slow time left, the weapon and how far to the fort
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 6, 6, 70, 8)
    Kit.set(0x8ea3b8)
    love.graphics.rectangle("fill", 7, 7, 68 * self.focus, 6)
    Kit.text(Level.WEAPONS[self.weapon], 6, 16, { align = "left", width = 90, size = 10 })
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 90, 6, 84, 8)
    Kit.set(0xf0c656)
    love.graphics.rectangle("fill", 91, 7, 82 * math.min(1, self.travelled / Level.LENGTH), 6)
end

return Level
