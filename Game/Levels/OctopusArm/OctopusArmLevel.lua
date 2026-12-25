-- A bonus outside the story: you are an octopus arm with a gun, fighting armed kites and bamboo-copters.
-- The crank swings the arm, up and down stretch it, and the button fires. The arm is a springy chain.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.OctopusArm, "Octopus Arm",
    "Crank to swing the arm, up and down to stretch it, F to shoot. Knock down fifteen flyers.")

local SEGMENTS = 14
local BASE_X, BASE_Y = 120, 232
Level.GOAL = 15

function Level:reset()
    self.hearts = 3
    self.aim = -math.pi / 2 -- the way the arm is asked to point
    self.reach = 100
    self.joints = {}
    for i = 0, SEGMENTS do
        self.joints[i] = { x = BASE_X, y = BASE_Y - i * 100 / SEGMENTS, vx = 0, vy = 0 }
    end
    self.bullets, self.flyers, self.bombs, self.puffs = {}, {}, {}, {}
    self.downed = 0
    self.spawnIn = 1
    self.cooldown = 0
end

-- The gun points along the outer half of the arm, so the wave near the tip does not throw it off
function Level:gunAngle()
    local tip, middle = self.joints[SEGMENTS], self.joints[SEGMENTS / 2]
    return math.atan2(tip.y - middle.y, tip.x - middle.x)
end

function Level:fire()
    if self.cooldown > 0 then return end
    self.cooldown = 0.18
    local tip, angle = self.joints[SEGMENTS], self:gunAngle()
    table.insert(self.bullets, { x = tip.x, y = tip.y, vx = math.cos(angle) * 260, vy = math.sin(angle) * 260 })
    Sfx.play("click")
end

function Level:moveArm(dt)
    self.aim = math.max(-math.pi + 0.15, math.min(-0.15, self.aim + InputManager.crankTurn))
    local stretch = (InputManager:isKeyUpPressed() and 1 or 0) - (InputManager:isKeyDownPressed() and 1 or 0)
    self.reach = math.max(50, math.min(170, self.reach + stretch * 90 * dt))

    for i = 1, SEGMENTS do
        local t = i / SEGMENTS
        local joint = self.joints[i]
        -- A slight wave along the arm, stronger in the middle
        local angle = self.aim + math.sin(self.time * 3 - i * 0.5) * 0.1 * math.sin(t * math.pi)
        local goalX, goalY = BASE_X + math.cos(angle) * self.reach * t, BASE_Y + math.sin(angle) * self.reach * t
        -- Each joint is on a spring, and the ones further out are looser
        local stiffness = 220 - 150 * t
        joint.vx = (joint.vx + (goalX - joint.x) * stiffness * dt) * (1 - math.min(0.9, 12 * dt))
        joint.vy = (joint.vy + (goalY - joint.y) * stiffness * dt) * (1 - math.min(0.9, 12 * dt))
        joint.x, joint.y = joint.x + joint.vx * dt, joint.y + joint.vy * dt
    end
end

function Level:spawnFlyer()
    local left = love.math.random() < 0.5
    table.insert(self.flyers, {
        x = left and -15 or 255, y = love.math.random(34, 120),
        vx = (left and 1 or -1) * love.math.random(24, 48),
        kind = love.math.random() < 0.5 and "kite" or "copter",
        bombIn = love.math.random() * 2 + 1.5,
    })
end

function Level:step(dt)
    self:moveArm(dt)
    self.cooldown = self.cooldown - dt
    if Kit.action() then self:fire() end

    self.spawnIn = self.spawnIn - dt
    if self.spawnIn <= 0 and #self.flyers < 4 then
        self:spawnFlyer()
        self.spawnIn = 1.4
    end

    for i = #self.flyers, 1, -1 do
        local flyer = self.flyers[i]
        flyer.x = flyer.x + flyer.vx * dt
        flyer.bombIn = flyer.bombIn - dt
        if flyer.bombIn <= 0 then
            table.insert(self.bombs, { x = flyer.x, y = flyer.y + 8, vy = 20 })
            flyer.bombIn = 3
        end
        if flyer.x < -30 or flyer.x > 270 then table.remove(self.flyers, i) end
    end

    for i = #self.bullets, 1, -1 do
        local bullet = self.bullets[i]
        bullet.x, bullet.y = bullet.x + bullet.vx * dt, bullet.y + bullet.vy * dt
        local gone = bullet.x < 0 or bullet.x > 240 or bullet.y < 0 or bullet.y > 240
        for j = #self.flyers, 1, -1 do
            local flyer = self.flyers[j]
            if not gone and Kit.distance(bullet.x, bullet.y, flyer.x, flyer.y) < 12 then
                table.remove(self.flyers, j)
                table.insert(self.puffs, { x = flyer.x, y = flyer.y, age = 0 })
                self.downed = self.downed + 1
                gone = true
                Sfx.play("thud")
            end
        end
        if gone then table.remove(self.bullets, i) end
    end

    for i = #self.bombs, 1, -1 do
        local bomb = self.bombs[i]
        bomb.vy = bomb.vy + 50 * dt
        bomb.y = bomb.y + bomb.vy * dt
        local hit = false
        for j = 1, SEGMENTS do
            local joint = self.joints[j]
            if Kit.distance(bomb.x, bomb.y, joint.x, joint.y) < 7 then
                hit = true
                joint.vy = joint.vy + 120
            end
        end
        if hit then self:hurt("The arm is done for") end
        if hit or bomb.y > 240 then table.remove(self.bombs, i) end
    end

    for i = #self.puffs, 1, -1 do
        self.puffs[i].age = self.puffs[i].age + dt
        if self.puffs[i].age > 0.4 then table.remove(self.puffs, i) end
    end

    if self.downed >= Level.GOAL then self:win("The sky is clear!") end
end

function Level:paint()
    Kit.set(0x8ea3b8)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    Kit.set(0x5a6e89)
    love.graphics.rectangle("fill", 0, 222, 240, 18)

    for _, flyer in ipairs(self.flyers) do
        if flyer.kind == "kite" then
            Kit.set(0x000000)
            love.graphics.polygon("fill", flyer.x, flyer.y - 12, flyer.x + 10, flyer.y, flyer.x, flyer.y + 12, flyer.x - 10, flyer.y)
            Kit.set(0x9d4e3d)
            love.graphics.polygon("fill", flyer.x, flyer.y - 10, flyer.x + 8, flyer.y, flyer.x, flyer.y + 10, flyer.x - 8, flyer.y)
            Kit.set(0x000000)
            love.graphics.line(flyer.x, flyer.y + 12, flyer.x - 4, flyer.y + 18, flyer.x + 2, flyer.y + 23)
        else
            local spin = math.abs(math.sin(self.time * 25)) * 13 + 2
            Kit.set(0x000000)
            love.graphics.rectangle("fill", flyer.x - spin, flyer.y - 9, spin * 2, 3)
            love.graphics.rectangle("fill", flyer.x - 1, flyer.y - 7, 2, 6)
            love.graphics.circle("fill", flyer.x, flyer.y + 3, 6)
            Kit.set(0xb57c5e)
            love.graphics.circle("fill", flyer.x, flyer.y + 3, 5)
        end
    end

    -- The arm: outline first, then the flesh, then suckers
    for pass, extra in ipairs({ 1.5, 0 }) do
        Kit.set(pass == 1 and 0x000000 or 0x9d4e3d)
        for i = 0, SEGMENTS do
            love.graphics.circle("fill", self.joints[i].x, self.joints[i].y, 11 - 7 * i / SEGMENTS + extra)
        end
    end
    Kit.set(0xd3b988)
    for i = 1, SEGMENTS - 1 do
        love.graphics.circle("fill", self.joints[i].x, self.joints[i].y, 2.5 - 1.5 * i / SEGMENTS)
    end
    local tip, angle = self.joints[SEGMENTS], self:gunAngle()
    love.graphics.push()
    love.graphics.translate(tip.x, tip.y)
    love.graphics.rotate(angle)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", -2, -4, 16, 8)
    love.graphics.rectangle("fill", 0, 0, 5, 9)
    Kit.set(0x858187)
    love.graphics.rectangle("fill", -1, -3, 14, 4)
    love.graphics.pop()

    Kit.set(0x000000)
    for _, bullet in ipairs(self.bullets) do love.graphics.circle("fill", bullet.x, bullet.y, 2.5) end
    for _, bomb in ipairs(self.bombs) do
        Kit.set(0x000000)
        love.graphics.circle("fill", bomb.x, bomb.y, 4)
        Kit.set(0xd98c46)
        love.graphics.rectangle("fill", bomb.x - 1, bomb.y - 7, 2, 3)
    end
    for _, puff in ipairs(self.puffs) do
        Kit.set(0xfdf197, 1 - puff.age * 2)
        love.graphics.circle("fill", puff.x, puff.y, 4 + puff.age * 30)
    end
    Kit.text(self.downed .. " / " .. Level.GOAL, 6, 4, { align = "left", width = 80 })
end

return Level
