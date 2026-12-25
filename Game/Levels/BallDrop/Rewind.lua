-- Winds the Ball Drop level back after the ball explodes.
-- While playing, record() saves where everything is each frame. After a death, turning the crank left goes
-- back through those moments (right goes forward again) and F or pushing the knob carries on from there.
local Rewind = {}
Rewind.__index = Rewind

local InputManager = require("Game.Input.InputManager")
local DrawText = require("Game.Custom.DrawText")

Rewind.MAX_SECONDS = 5 -- furthest back from the moment of death
-- Carrying on from closer than this steps back to it first, or the ball would only hit the same thing again
Rewind.MIN_SECONDS = 0.5
-- Longer than MAX_SECONDS, so dying again right after a rewind can still go the full distance back
Rewind.HISTORY_SECONDS = 30

local SECONDS_PER_CRANK = 2.5 -- holding J goes back 2 seconds every second
local SECONDS_PER_CLICK = 0.15 -- a full turn of the 20-click knob goes back 3 seconds

local function saveBody(collider)
    local body = collider.body
    local x, y = body:getPosition()
    local vx, vy = body:getLinearVelocity()
    return { x, y, body:getAngle(), vx, vy, body:getAngularVelocity() }
end

local function restoreBody(collider, saved)
    local body = collider.body
    body:setPosition(saved[1], saved[2])
    body:setAngle(saved[3])
    body:setLinearVelocity(saved[4], saved[5])
    body:setAngularVelocity(saved[6])
    body:setAwake(true)
end

-- `colliders` is every collider in the level that can move
function Rewind.new(level, colliders)
    return setmetatable({
        level = level,
        colliders = colliders,
        moments = {}, -- moments[first] is the oldest, moments[last] the newest
        first = 1,
        last = 0,
        clock = 0,
        active = false,
        seconds = 0, -- how far back we are now
    }, Rewind)
end

function Rewind:record(dt)
    local level = self.level
    self.clock = self.clock + dt

    local bodies = {}
    for i, collider in ipairs(self.colliders) do
        bodies[i] = saveBody(collider)
    end

    self.last = self.last + 1
    self.moments[self.last] = {
        time = self.clock,
        bodies = bodies,
        ballRotation = level.ball.ballRotation,
        worldRotation = level.worldRotation,
        cameraRotation = level.cameraRotation,
        cameraX = level.cameraX,
        cameraY = level.cameraY,
        zoom = level.currentZoom,
        stars = level.starsCollected,
        blocker = level.blocker:save(),
        course = level.course:save(),
    }

    while self.clock - self.moments[self.first].time > Rewind.HISTORY_SECONDS do
        self.moments[self.first] = nil
        self.first = self.first + 1
    end
end

function Rewind:begin()
    self.active = true
    self.seconds = 0
    self.current = self.last
end

-- The furthest back we can go: less than MAX_SECONDS near the start of the level
function Rewind:limit()
    local recorded = self.moments[self.last].time - self.moments[self.first].time
    return math.min(Rewind.MAX_SECONDS, recorded)
end

function Rewind:update()
    local turn = InputManager:getCrankValue() * SECONDS_PER_CRANK
    local clicks = InputManager:getKnobClicks()
    if clicks ~= 0 then turn = clicks * SECONDS_PER_CLICK end

    if turn ~= 0 then
        self.seconds = math.max(0, math.min(self:limit(), self.seconds - turn))
        self:show(self.seconds)
    end

    if InputManager:isEventFKeyPressed() or InputManager:isEventKY040ButtonPressed() then
        self:resume()
    end
end

-- Put the level back to how it was that many seconds before the end
function Rewind:show(seconds)
    local target = self.moments[self.last].time - seconds
    while self.current > self.first and self.moments[self.current].time > target do
        self.current = self.current - 1
    end
    while self.current < self.last and self.moments[self.current + 1].time <= target do
        self.current = self.current + 1
    end
    self:restore(self.moments[self.current])
end

function Rewind:restore(moment)
    local level = self.level
    for i, collider in ipairs(self.colliders) do
        restoreBody(collider, moment.bodies[i])
    end

    level.ball:revive(moment.ballRotation)
    level.blocker:restore(moment.blocker)
    level.course:restore(moment.course)
    level:setStarsCollected(moment.stars)

    level.worldRotation = moment.worldRotation
    level.cameraRotation = moment.cameraRotation
    level.cameraX, level.cameraY = moment.cameraX, moment.cameraY
    level.currentZoom = moment.zoom
    level.cam:rotateTo(moment.cameraRotation)
    level.cam:zoomTo(moment.zoom)
    level.cam:lookAt(moment.cameraX, moment.cameraY)
end

-- Carry on from the moment on screen and forget what came after it
function Rewind:resume()
    self.seconds = math.max(self.seconds, math.min(Rewind.MIN_SECONDS, self:limit()))
    self:show(self.seconds)
    for i = self.current + 1, self.last do
        self.moments[i] = nil
    end
    self.last = self.current
    self.clock = self.moments[self.last].time
    self.active = false
end

function Rewind:draw(scale, offsetX, offsetY)
    local x, y, width, height = 6, BASE_H - 58, BASE_W - 12, 52
    local white = { r = 1, g = 1, b = 1, a = 1 }
    local gray = { r = 0.8, g = 0.8, b = 0.8, a = 1 }

    love.graphics.push()
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale, scale)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", x, y, width, height, 4, 4)
    love.graphics.setColor(0.35, 0.35, 0.35, 1)
    love.graphics.rectangle("fill", x + 8, y + 42, width - 16, 4)
    -- The bar empties to the left as time goes back
    local limit = self:limit()
    local left = limit > 0 and 1 - self.seconds / limit or 0
    love.graphics.setColor(1, 200/255, 51/255, 1)
    love.graphics.rectangle("fill", x + 8, y + 42, (width - 16) * left, 4)
    love.graphics.pop()

    local function line(text, hint, lineY)
        DrawText.print(text, x + 8, lineY, scale, offsetX, offsetY, { fontSize = 13, valign = "middle", color = white })
        DrawText.print(hint, x + width - 8, lineY, scale, offsetX, offsetY, {
            fontSize = 11, align = "right", valign = "middle", color = gray,
        })
    end
    line("Hold J / crank left: rewind", string.format("%.1f s", self.seconds), y + 12)
    line("F / push knob: go", "Down: menu", y + 30)
    love.graphics.setColor(1, 1, 1, 1)
end

return Rewind
