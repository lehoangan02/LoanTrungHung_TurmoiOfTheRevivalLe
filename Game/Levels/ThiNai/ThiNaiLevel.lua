-- Thị Nại, 1801: the night raid on the Tây Sơn fleet. See Documents/Design/thi-nai.md for the story.
-- The crank is the tiller, up and down set the oars, and the button fires both sides. Sink the three
-- great ships. Burning wrecks glare on the water, as the sun does in P-Racing.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.ThiNai, "Thị Nại, 1801",
    "Crank to steer, up and down for the oars, F fires both sides. Sink the three great ships.")

local SEA_W, SEA_H = 520, 720
local TOP_SPEED = 55
local RANGE = 110
Level.SHORE_GUNS = { { x = 30, y = 250 }, { x = 490, y = 250 } } -- Nhạn Châu and Tam Tòa hill

local function ship(x, y, heading, great)
    return { x = x, y = y, heading = heading, great = great, health = great and 6 or 2,
        length = great and 46 or 24, speed = 0, reload = 1, sinking = nil }
end

function Level:reset()
    self.hearts = 5
    self.me = ship(260, 660, -math.pi / 2, false)
    self.me.speed = 25
    self.fleet = {
        ship(150, 200, 0, true), ship(290, 170, 0, true), ship(390, 230, 0, true),
        ship(120, 330, 0.3, false), ship(260, 310, -0.2, false), ship(400, 360, 0.2, false),
    }
    self.balls, self.splashes, self.wake = {}, {}, {}
    self.reload = 0
    self.shoreReload = 4
end

function Level:remaining()
    local count = 0
    for _, other in ipairs(self.fleet) do
        if other.great and not other.sinking then count = count + 1 end
    end
    return count
end

local function fireFrom(self, x, y, angle, mine)
    table.insert(self.balls, { x = x, y = y, vx = math.cos(angle) * 150, vy = math.sin(angle) * 150, left = RANGE / 150, mine = mine })
end

-- Both broadsides at once, at right angles to the keel
function Level:broadside()
    if self.reload > 0 then return end
    self.reload = 1.2
    local me = self.me
    for side = -1, 1, 2 do
        for i = -1, 1, 2 do
            fireFrom(self, me.x + math.cos(me.heading) * i * 7, me.y + math.sin(me.heading) * i * 7,
                me.heading + side * math.pi / 2, true)
        end
    end
    Sfx.play("boom")
    self:shake(1.5)
end

-- Is the point within the hull? Returns true for a hit on a ship seen as a row of circles
local function onHull(point, other)
    for i = -1, 1 do
        local x = other.x + math.cos(other.heading) * i * other.length / 3
        local y = other.y + math.sin(other.heading) * i * other.length / 3
        if Kit.distance(point.x, point.y, x, y) < other.length / 4 + 2 then return true end
    end
    return false
end

function Level:hitShip(other)
    other.health = other.health - 1
    if other.health <= 0 then
        other.sinking = 0
        Sfx.play("boom")
        if other.great then self:say(self:remaining() > 0 and self:remaining() .. " great ships left" or "The fleet is burning", 1.5) end
    end
end

function Level:updateMe(dt)
    local me = self.me
    me.heading = me.heading + InputManager.crankTurn * 0.6
    local oars = (InputManager:isKeyUpPressed() and 1 or 0) - (InputManager:isKeyDownPressed() and 1 or 0)
    me.speed = math.max(-15, math.min(TOP_SPEED, me.speed + oars * 40 * dt))
    local x, y = me.x + math.cos(me.heading) * me.speed * dt, me.y + math.sin(me.heading) * me.speed * dt
    if x < 20 or x > SEA_W - 20 or y < 20 or y > SEA_H - 20 then
        me.speed = 0
    else
        me.x, me.y = x, y
    end
    -- Ramming: both ships are damaged and yours bounces back
    for _, other in ipairs(self.fleet) do
        if not other.sinking and Kit.distance(me.x, me.y, other.x, other.y) < (me.length + other.length) / 2.4 then
            local away = math.atan2(me.y - other.y, me.x - other.x)
            me.x, me.y = me.x + math.cos(away) * 8, me.y + math.sin(away) * 8
            me.speed = -12
            if self:hurt("Your boat went down") then self:hitShip(other) end
        end
    end
    table.insert(self.wake, { x = me.x - math.cos(me.heading) * 14, y = me.y - math.sin(me.heading) * 14, age = 0 })
end

function Level:step(dt)
    self.reload = self.reload - dt
    self:updateMe(dt)
    if Kit.action() then self:broadside() end

    local me = self.me
    for _, other in ipairs(self.fleet) do
        if other.sinking then
            other.sinking = other.sinking + dt
        else
            other.reload = other.reload - dt
            local distance = Kit.distance(me.x, me.y, other.x, other.y)
            if other.reload <= 0 and distance < RANGE * 0.9 then
                -- They fire from whichever side faces you, so the bow and stern are safe places
                local to = math.atan2(me.y - other.y, me.x - other.x)
                local off = math.abs(math.sin(to - other.heading))
                if off > 0.6 then
                    fireFrom(self, other.x, other.y, to + (love.math.random() - 0.5) * 0.25, false)
                    other.reload = other.great and 1.8 or 3
                end
            end
        end
    end

    self.shoreReload = self.shoreReload - dt
    if self.shoreReload <= 0 then
        self.shoreReload = 3.5
        for _, gun in ipairs(Level.SHORE_GUNS) do
            if Kit.distance(me.x, me.y, gun.x, gun.y) < 220 then
                -- A splash is marked first: row away from it
                table.insert(self.splashes, { x = me.x, y = me.y, wait = 1.4 })
            end
        end
    end
    for i = #self.splashes, 1, -1 do
        local splash = self.splashes[i]
        splash.wait = splash.wait - dt
        if splash.wait <= 0 then
            if Kit.distance(me.x, me.y, splash.x, splash.y) < 14 then self:hurt("Your boat went down") end
            Sfx.play("splash")
            table.remove(self.splashes, i)
        end
    end

    for i = #self.balls, 1, -1 do
        local ball = self.balls[i]
        ball.x, ball.y = ball.x + ball.vx * dt, ball.y + ball.vy * dt
        ball.left = ball.left - dt
        local gone = ball.left <= 0
        if ball.mine then
            for _, other in ipairs(self.fleet) do
                if not gone and not other.sinking and onHull(ball, other) then
                    gone = true
                    self:hitShip(other)
                end
            end
        elseif onHull(ball, me) then
            gone = true
            self:hurt("Your boat went down")
        end
        if gone then table.remove(self.balls, i) end
    end

    for i = #self.wake, 1, -1 do
        self.wake[i].age = self.wake[i].age + dt
        if self.wake[i].age > 1.2 then table.remove(self.wake, i) end
    end

    if self:remaining() == 0 then self:win("The bay is yours!") end
end

local function drawShip(other, colour, sail)
    local sunk = other.sinking or 0
    if sunk > 4 then return end
    local fade = 1 - sunk / 4
    local l, w = other.length / 2, other.length / 6
    love.graphics.push()
    love.graphics.translate(other.x, other.y)
    love.graphics.rotate(other.heading)
    Kit.set(0x000000, fade)
    love.graphics.polygon("fill", l + 3, 0, l / 2, -w - 1, -l - 1, -w - 1, -l - 1, w + 1, l / 2, w + 1)
    Kit.set(colour, fade)
    love.graphics.polygon("fill", l, 0, l / 2, -w, -l, -w, -l, w, l / 2, w)
    Kit.set(sail, fade)
    love.graphics.rectangle("fill", -l / 3, -w - 3, 4, 2 * w + 6)
    if other.great then love.graphics.rectangle("fill", l / 4, -w - 2, 4, 2 * w + 4) end
    love.graphics.pop()
    if other.sinking then
        for i = 1, 4 do
            Kit.set(i % 2 == 0 and 0xf0c656 or 0xd98c46, fade)
            love.graphics.circle("fill", other.x + math.sin(i * 2 + sunk * 9) * l / 2, other.y - i * 4 - math.sin(sunk * 7 + i) * 3, 6 - i)
        end
    end
end

-- P-Racing's glare: a small hexagon, a brighter one and a large faint circle in a line that swings as
-- the boat turns, drawn as dots fixed to the screen
local function glare(self, x, y)
    local dx, dy = 120 - x, 120 - y
    local swing = self.me.heading + math.pi / 2
    local cos, sin = math.cos(swing * 0.3), math.sin(swing * 0.3)
    dx, dy = dx * cos - dy * sin, dx * sin + dy * cos
    local spots = { { 0.6, 7, 6, 2 }, { 1.1, 12, 6, 2 }, { 1.7, 30, 32, 4 } }
    for _, spot in ipairs(spots) do
        local along, radius, sides, gap = unpack(spot)
        local cx, cy = x + dx * along, y + dy * along
        Kit.set(0xfdf197, 0.8)
        for py = math.floor((cy - radius) / gap) * gap, cy + radius, gap do
            for px = math.floor((cx - radius) / gap) * gap, cx + radius, gap do
                local ox, oy = px - cx, py - cy
                local inside = sides == 32 and ox * ox + oy * oy < radius * radius
                    or math.abs(oy) < radius * 0.87 and math.abs(ox) < radius - math.abs(oy) * 0.58
                if inside then love.graphics.points(px + 0.5, py + 0.5) end
            end
        end
    end
end

function Level:paint()
    local me = self.me
    local camX = math.max(0, math.min(SEA_W - 240, me.x - 120))
    local camY = math.max(0, math.min(SEA_H - 240, me.y - 150))
    Kit.set(0x1f2a44)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    love.graphics.push()
    love.graphics.translate(-camX, -camY)
    Kit.set(0x3a4a6e)
    for i = 0, 130 do
        local x, y = (i * 97) % SEA_W, (i * 61) % SEA_H + math.sin(self.time + i) * 2
        love.graphics.line(x, y, x + 8, y)
    end
    -- The two shores, with their guns
    for _, gun in ipairs(Level.SHORE_GUNS) do
        Kit.set(0x314840)
        love.graphics.ellipse("fill", gun.x < SEA_W / 2 and 0 or SEA_W, gun.y, 46, 120)
        Kit.set(0x000000)
        love.graphics.rectangle("fill", gun.x - 8, gun.y - 5, 16, 10)
    end
    for _, spot in ipairs(self.wake) do
        Kit.set(0xffffff, 0.35 * (1 - spot.age / 1.2))
        love.graphics.circle("fill", spot.x, spot.y, 1 + spot.age * 4)
    end
    for _, splash in ipairs(self.splashes) do
        Kit.set(0xd9452a)
        love.graphics.circle("line", splash.x, splash.y, 6 + splash.wait * 10)
        love.graphics.circle("line", splash.x, splash.y, 14)
    end
    for _, other in ipairs(self.fleet) do
        drawShip(other, other.great and 0x9d4e3d or 0x655545, 0xd3b988)
    end
    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then drawShip(me, 0xb57c5e, 0xffffff) end
    for _, ball in ipairs(self.balls) do
        Kit.set(ball.mine and 0xffffff or 0xf0c656)
        love.graphics.circle("fill", ball.x, ball.y, 2)
    end
    love.graphics.pop()

    for _, other in ipairs(self.fleet) do
        if other.sinking and other.sinking < 4 then
            local x, y = other.x - camX, other.y - camY
            if x > -20 and x < 260 and y > -20 and y < 260 then glare(self, x, y) end
        end
    end

    -- Arrows to the great ships that are off the screen
    for _, other in ipairs(self.fleet) do
        local x, y = other.x - camX, other.y - camY
        if other.great and not other.sinking and (x < 0 or x > 240 or y < 0 or y > 240) then
            local angle = math.atan2(y - 120, x - 120)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(Kit.image("Resources/Images/shared/ExitArrow.png"), 120 + math.cos(angle) * 100,
                120 + math.sin(angle) * 100, angle - math.pi / 2, 1, 1, 7, 8)
        end
    end
    Kit.text("Great ships: " .. self:remaining(), 6, 4, { align = "left", width = 120, color = { 1, 1, 1, 1 } })
end

return Level
