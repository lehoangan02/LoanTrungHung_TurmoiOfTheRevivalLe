-- December 1788: Nguyễn Văn Tuyết rides from Thăng Long to Phú Xuân with news of the Qing invasion,
-- changing to a fresh horse at each relay station. The crank steers.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.CourierRide, "Ride to Phú Xuân",
    "Crank to steer. Stop for a fresh horse at the stations before this one is spent.")

Level.LENGTH = 3600    -- road still to ride, in pixels
local SPEED = 90
local STATION_EVERY = 800
local STEER = 40       -- pixels sideways for each radian of crank
local HORSE_Y = 180

function Level:reset()
    self.hearts = 3
    self.x = 120
    self.ridden = 0
    self.stamina = 1
    self.things = {}
    -- Obstacles are placed once, so every ride is the same road
    local at = 260
    while at < Level.LENGTH - 120 do
        local kind = ({ "log", "rock", "cart" })[love.math.random(3)]
        table.insert(self.things, { at = at, x = love.math.random(62, 178), kind = kind })
        at = at + love.math.random(80, 130)
    end
    for station = STATION_EVERY, Level.LENGTH - 200, STATION_EVERY do
        table.insert(self.things, { at = station, x = station % (STATION_EVERY * 2) == 0 and 62 or 178, kind = "station" })
    end
end

function Level:step(dt)
    self.x = math.max(52, math.min(188, self.x + InputManager.crankTurn * STEER))
    local speed = SPEED * (self.stamina > 0.25 and 1 or 0.6)
    local before = self.ridden
    self.ridden = self.ridden + speed * dt
    self.stamina = self.stamina - dt / 16
    if self.stamina <= 0 then self:lose("The horse collapsed") end

    for _, thing in ipairs(self.things) do
        if not thing.done and thing.at >= before - 6 and thing.at <= self.ridden + 6 then
            if thing.kind == "station" then
                if math.abs(self.x - thing.x) < 26 then
                    thing.done = true
                    self.stamina = 1
                    self:say("A fresh horse", 1.2)
                    Sfx.play("star")
                end
            elseif math.abs(self.x - thing.x) < (thing.kind == "log" and 22 or 14) then
                thing.done = true
                self:hurt("Thrown from the horse")
            end
        end
    end

    if self.ridden >= Level.LENGTH then self:win("Phú Xuân knows!") end
end

function Level:paint()
    Kit.set(0x4b7a5f)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 44, 0, 152, 240)
    Kit.set(0x8a6f30)
    local scroll = self.ridden % 40
    for y = -40, 240, 40 do
        love.graphics.rectangle("fill", 84, y + scroll, 3, 12)
        love.graphics.rectangle("fill", 154, y + scroll + 20, 3, 12)
    end
    for i = 0, 11 do
        local y = (i * 46 + self.ridden) % 280 - 20
        local x = (i % 2 == 0) and 12 + (i * 7) % 18 or 206 + (i * 11) % 20
        Kit.set(0x000000)
        love.graphics.circle("fill", x, y, 11)
        Kit.set(0x3d5c4a)
        love.graphics.circle("fill", x, y, 10)
    end

    for _, thing in ipairs(self.things) do
        local y = HORSE_Y - (thing.at - self.ridden)
        if y > -30 and y < 260 then
            local x = thing.x
            if thing.kind == "station" then
                Kit.set(0x000000)
                love.graphics.rectangle("fill", x - 21, y - 17, 42, 34)
                Kit.set(0x9d4e3d)
                love.graphics.polygon("fill", x - 23, y - 8, x, y - 24, x + 23, y - 8)
                Kit.set(0xcdc6b9)
                love.graphics.rectangle("fill", x - 18, y - 8, 36, 23)
                if not thing.done then
                    Kit.text("TRẠM", x, y - 6, { size = 9, width = 44 })
                end
            elseif thing.kind == "log" then
                Kit.set(0x000000)
                love.graphics.rectangle("fill", x - 18, y - 6, 36, 12, 5, 5)
                Kit.set(0xb57c5e)
                love.graphics.rectangle("fill", x - 17, y - 5, 34, 10, 4, 4)
            elseif thing.kind == "rock" then
                Kit.set(0x000000)
                love.graphics.circle("fill", x, y, 10)
                Kit.set(0x858187)
                love.graphics.circle("fill", x, y, 9)
            else
                Kit.set(0x000000)
                love.graphics.rectangle("fill", x - 10, y - 9, 20, 18)
                Kit.set(0x8a6f30)
                love.graphics.rectangle("fill", x - 9, y - 8, 18, 16)
                Kit.set(0x000000)
                love.graphics.circle("fill", x - 10, y + 7, 5)
                love.graphics.circle("fill", x + 10, y + 7, 5)
            end
        end
    end

    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then
        local x, bob = self.x, math.sin(self.ridden / 6) * 2
        Kit.set(0x000000)
        love.graphics.ellipse("fill", x, HORSE_Y + bob, 9, 17)
        love.graphics.ellipse("fill", x, HORSE_Y - 17 + bob, 5, 8)
        Kit.set(0x655545)
        love.graphics.ellipse("fill", x, HORSE_Y + bob, 7, 15)
        love.graphics.ellipse("fill", x, HORSE_Y - 17 + bob, 3, 6)
        Kit.set(0x000000)
        love.graphics.circle("fill", x, HORSE_Y - 2, 8)
        Kit.set(0x9d4e3d)
        love.graphics.circle("fill", x, HORSE_Y - 2, 7)
        Kit.set(0xf0c656)
        love.graphics.circle("fill", x, HORSE_Y - 5, 4)
    end

    -- Stamina, and the days from 17 to 21 December
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 6, 6, 70, 9)
    Kit.set(self.stamina > 0.25 and 0xf0c656 or 0xd9452a)
    love.graphics.rectangle("fill", 7, 7, 68 * math.max(0, self.stamina), 7)
    local day = 17 + math.floor(4 * math.min(1, self.ridden / Level.LENGTH))
    Kit.text(day .. " December", 8, 17, { size = 10, align = "left", width = 100, color = { 1, 1, 1, 1 } })
end

return Level
