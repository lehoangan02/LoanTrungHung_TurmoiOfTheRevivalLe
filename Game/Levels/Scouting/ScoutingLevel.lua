-- Scouting the Qing camps with a spyglass, sketching what is there. The crank swings left and right,
-- up and down tilt, and moving your face closer to the screen zooms in (VL53L0X). Without the sensor,
-- right and left zoom in and out. A sketch counts if the target is near the middle and the zoom fits.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Distance = require("Game.Input.Distance")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.Scouting, "Scout the Camps",
    "Crank left and right, up and down to tilt. Lean in (or press right) to zoom. F sketches what is in the middle.")

local WORLD_W, WORLD_H = 900, 360
Level.ZOOM_MIN, Level.ZOOM_MAX = 1, 3
Level.GOOD_FROM, Level.GOOD_TO = 1.8, 2.6 -- the zoom a sketch needs
Level.NEAR = 14                           -- screen pixels from the middle
local TURN = 80                           -- world pixels for each radian of crank
local NEAR_MM, FAR_MM = 150, 450          -- face distance for full zoom and no zoom

function Level:reset()
    self.x, self.y, self.zoom = 450, 200, 1
    self.sketches = 12
    self.flash = 0
    self.targets = {
        { x = 120, y = 210, name = "the cannons" }, { x = 290, y = 150, name = "the commander's tent" },
        { x = 520, y = 255, name = "the horses" }, { x = 660, y = 170, name = "the grain stores" },
        { x = 810, y = 230, name = "the floating bridge" },
    }
end

function Level:found()
    local count = 0
    for _, target in ipairs(self.targets) do
        if target.done then count = count + 1 end
    end
    return count
end

function Level:sketch()
    self.sketches = self.sketches - 1
    self.flash = 0.3
    Sfx.play("click")
    local message = "Nothing of use there"
    for _, target in ipairs(self.targets) do
        if not target.done and Kit.distance(target.x, target.y, self.x, self.y) * self.zoom <= Level.NEAR then
            if self.zoom < Level.GOOD_FROM then message = "Too far to draw " .. target.name
            elseif self.zoom > Level.GOOD_TO then message = "Too close to see all of " .. target.name
            else
                target.done = true
                message = "Sketched " .. target.name
                Sfx.play("star")
            end
            break
        end
    end
    self:say(message, 1.5)
    if self:found() == #self.targets then self:win("The camps are mapped!")
    elseif self.sketches <= 0 then self:lose("Out of paper") end
end

function Level:step(dt)
    self.x = math.max(60, math.min(WORLD_W - 60, self.x + InputManager.crankTurn * TURN / self.zoom))
    local tilt = (InputManager:isKeyDownPressed() and 1 or 0) - (InputManager:isKeyUpPressed() and 1 or 0)
    self.y = math.max(110, math.min(WORLD_H - 60, self.y + tilt * 60 * dt / self.zoom))

    local face = Distance.read()
    if face then
        local near = math.max(0, math.min(1, (FAR_MM - face) / (FAR_MM - NEAR_MM)))
        local goal = Level.ZOOM_MIN + (Level.ZOOM_MAX - Level.ZOOM_MIN) * near
        self.zoom = self.zoom + (goal - self.zoom) * math.min(1, dt * 8)
    else
        local lean = (InputManager:isKeyRightPressed() and 1 or 0) - (InputManager:isKeyLeftPressed() and 1 or 0)
        self.zoom = math.max(Level.ZOOM_MIN, math.min(Level.ZOOM_MAX, self.zoom + lean * dt))
    end

    self.flash = math.max(0, self.flash - dt)
    if Kit.action() then self:sketch() end
end

local function tent(x, y, size, colour)
    Kit.set(0x000000)
    love.graphics.polygon("fill", x - size - 1, y + 1, x, y - size - 1, x + size + 1, y + 1)
    Kit.set(colour)
    love.graphics.polygon("fill", x - size, y, x, y - size, x + size, y)
end

local function drawTarget(target)
    local x, y = target.x, target.y
    if target.name == "the cannons" then
        for i = -1, 1 do
            Kit.set(0x000000)
            love.graphics.rectangle("fill", x + i * 12 - 4, y - 3, 12, 5)
            love.graphics.circle("fill", x + i * 12 - 2, y + 3, 3)
        end
    elseif target.name == "the commander's tent" then
        tent(x, y + 8, 18, 0xf0c656)
        Kit.set(0x000000)
        love.graphics.line(x, y - 10, x, y - 24)
        Kit.set(0x9d4e3d)
        love.graphics.rectangle("fill", x, y - 24, 12, 7)
    elseif target.name == "the horses" then
        for i = -1, 1 do
            Kit.set(0x000000)
            love.graphics.ellipse("fill", x + i * 13, y, 6, 4)
            love.graphics.rectangle("fill", x + i * 13 + 4, y - 7, 3, 6)
            love.graphics.line(x + i * 13 - 3, y + 2, x + i * 13 - 3, y + 8)
            love.graphics.line(x + i * 13 + 3, y + 2, x + i * 13 + 3, y + 8)
        end
    elseif target.name == "the grain stores" then
        for i = -1, 1 do
            Kit.set(0x000000)
            love.graphics.rectangle("fill", x + i * 14 - 6, y - 8, 12, 16)
            Kit.set(0xd3b988)
            love.graphics.rectangle("fill", x + i * 14 - 5, y - 7, 10, 14)
            tent(x + i * 14, y - 7, 7, 0x8a6f30)
        end
    else
        Kit.set(0x5a6e89)
        love.graphics.rectangle("fill", x - 30, y - 10, 60, 20)
        Kit.set(0xb57c5e)
        love.graphics.rectangle("fill", x - 30, y - 3, 60, 6)
        Kit.set(0x000000)
        for i = -30, 30, 10 do love.graphics.line(x + i, y - 5, x + i, y + 5) end
    end
end

function Level:paint()
    love.graphics.push()
    love.graphics.translate(120, 120)
    love.graphics.scale(self.zoom)
    love.graphics.translate(-self.x, -self.y)
    Kit.set(0x8ea3b8)
    love.graphics.rectangle("fill", -200, -200, WORLD_W + 400, 300)
    Kit.set(0x3d5c4a)
    for x = -100, WORLD_W + 100, 90 do
        love.graphics.ellipse("fill", x, 110, 70, 30 + (x * 7) % 25)
    end
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", -200, 100, WORLD_W + 400, 400)
    -- Ordinary tents and banners all over the camp
    for i = 0, 34 do
        local x, y = 30 + (i * 137) % 850, 125 + (i * 89) % 190
        local clear = true
        for _, target in ipairs(self.targets) do
            if Kit.distance(x, y, target.x, target.y) < 42 then clear = false end
        end
        if clear then tent(x, y, 9, 0xcdc6b9) end
    end
    for _, target in ipairs(self.targets) do
        drawTarget(target)
        if target.done then
            Kit.set(0x9d4e3d)
            love.graphics.circle("line", target.x, target.y, 24)
        end
    end
    love.graphics.pop()

    -- The spyglass: black all round a circle
    love.graphics.stencil(function() love.graphics.circle("fill", 120, 120, 104) end, "replace", 1)
    love.graphics.setStencilTest("equal", 0)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    love.graphics.setStencilTest()
    Kit.set(0xb57c5e)
    love.graphics.circle("line", 120, 120, 104)
    Kit.set(self.zoom >= Level.GOOD_FROM and self.zoom <= Level.GOOD_TO and 0x3d5c4a or 0x000000)
    love.graphics.circle("line", 120, 120, Level.NEAR)
    love.graphics.line(120, 100, 120, 110)
    love.graphics.line(120, 130, 120, 140)

    -- Zoom bar with the useful part marked
    local function at(zoom) return 190 - 140 * (zoom - Level.ZOOM_MIN) / (Level.ZOOM_MAX - Level.ZOOM_MIN) end
    Kit.set(0x595652)
    love.graphics.rectangle("fill", 228, 50, 6, 140)
    Kit.set(0x4b7a5f)
    love.graphics.rectangle("fill", 228, at(Level.GOOD_TO), 6, at(Level.GOOD_FROM) - at(Level.GOOD_TO))
    Kit.set(0xffffff)
    love.graphics.rectangle("fill", 225, at(self.zoom) - 1, 12, 3)

    local white = { 1, 1, 1, 1 }
    Kit.text(self:found() .. " / " .. #self.targets, 6, 4, { align = "left", width = 60, color = white })
    Kit.text(self.sketches .. " sheets", 234, 4, { align = "right", width = 90, color = white })
    if self.flash > 0 then
        Kit.set(0xffffff, self.flash * 3)
        love.graphics.circle("fill", 120, 120, 104)
    end
end

return Level
