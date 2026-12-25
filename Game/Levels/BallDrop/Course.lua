-- What Ball Drop has on top of its Tiled map: two more stars, the heavy bar, the minecart and the hard last part.
-- The level has three parts: the simple one at the top, stars and gadgets in the middle, traps at the bottom.
local Sfx = require("Game.Audio.Sfx")

local Course = {}
Course.__index = Course

Course.FINISH_Y = 1760

-- Stars in the order they get harder to reach. The other three are in the map.
Course.STARS = {
    { x = 100, y = 364, width = 16, height = 16 },  -- a small tilt right from the start
    { x = 196, y = 1668, width = 16, height = 16 }, -- between the fires at the very bottom
}

local BAR = { x = 24, y = 1440, length = 104, height = 9 }

-- Flat or sloped walls: centre x, centre y, width, height, degrees
local WALLS = {
    { 172, 1453, 104, 16, 0 }, -- what the heavy bar rests on, the gate to the last part
    { 192, 800, 56, 10, 0 },   -- the minecart's ledge
    { 166, 1500, 120, 10, -16 },
    { 46, 1620, 60, 10, 0 },
    { 196, 1620, 56, 10, 0 },
}
local TRAPDOOR = { 122, 1620, 92, 8 }
local SPIKES = { { 16, 1716 }, { 48, 1716 }, { 80, 1716 }, { 112, 1716 }, { 144, 1716 } }
local FIRES = { { 26, 1520 }, { 168, 1690 }, { 222, 1668 } }
local PATROLS = { { from = 40, to = 190, y = 1572, speed = 36 } }

local function box(level, x, y, width, height, degrees, kind)
    local collider = level.world:newCollider("Rectangle", { x, y, width, height })
    collider:setType(kind or "static")
    if degrees and degrees ~= 0 then collider:setAngle(math.rad(degrees)) end
    return collider
end

local function image(path)
    local img = love.graphics.newImage(path)
    img:setFilter("nearest", "nearest")
    return img
end

function Course.new(level)
    local self = setmetatable({ level = level, clock = 0, cartTaken = false, armored = false, safeFor = 0 }, Course)

    self.walls = {}
    for _, wall in ipairs(WALLS) do
        local collider = box(level, wall[1], wall[2], wall[3], wall[4], wall[5])
        collider.fixture:setCategory(level.CATEGORY_WALLS)
        table.insert(self.walls, { collider = collider, w = wall[3], h = wall[4] })
    end

    -- The heavy bar: hinged on the left, resting flat. Turn the world over to swing it up.
    local anchor = box(level, BAR.x - 6, BAR.y, 4, 4)
    anchor.fixture:setSensor(true)
    local bar = box(level, BAR.x + BAR.length / 2, BAR.y, BAR.length, BAR.height, 0, "dynamic")
    bar.fixture:setDensity(12)
    bar.body:resetMassData()
    bar.body:setGravityScale(0.45)
    bar.body:setAngularDamping(1.2)
    bar.body:setSleepingAllowed(false)
    local joint = love.physics.newRevoluteJoint(anchor.body, bar.body, BAR.x, BAR.y, false)
    joint:setLimits(math.rad(-86), 0)
    joint:setLimitsEnabled(true)
    self.bar, self.barJoint = bar, joint

    self.trapdoor = box(level, TRAPDOOR[1], TRAPDOOR[2], TRAPDOOR[3], TRAPDOOR[4])
    self.trapdoor.isTrapdoor = true
    self.trapdoorTimer = nil -- seconds since the ball first touched it

    self.hazards = {}
    for _, at in ipairs(SPIKES) do
        local spike = box(level, at[1] + 16, at[2] + 4, 30, 8)
        spike.isEnemy = true
    end
    for _, at in ipairs(FIRES) do
        local fire = box(level, at[1], at[2], 10, 12)
        fire.fixture:setSensor(true)
        fire.isEnemy = true
    end
    self.patrols = {}
    for _, patrol in ipairs(PATROLS) do
        local soldier = box(level, patrol.from, patrol.y, 10, 22, 0, "kinematic")
        soldier.fixture:setSensor(true)
        soldier.isEnemy = true
        table.insert(self.patrols, { collider = soldier, from = patrol.from, to = patrol.to, y = patrol.y, speed = patrol.speed })
    end

    self.cart = box(level, 192, 785, 20, 16)
    self.cart.fixture:setSensor(true)
    self.cart.isCart = true

    for _, star in ipairs(Course.STARS) do
        level:addStar({ x = star.x, y = star.y, width = star.width, height = star.height, gid = level.starGid,
            properties = {}, rotation = 0, visible = true })
    end

    self.fireImage = image("Resources/Images/burning_loop_2.png")
    self.cartImage = image("Resources/Images/Minecart.png")
    self.spikeImage = image("Resources/Images/FloorSpikes.png")
    self.soldierImage = image("Resources/Images/QingSoldier.png")
    self.blast = image("Resources/Images/explode.png")
    self.blastTime = nil
    return self
end

function Course:takeCart()
    if self.cartTaken then return end
    self.cartTaken, self.armored = true, true
    Sfx.play("click")
end

-- A hit while riding the minecart blows up the cart instead of the ball. Returns true if the ball is saved.
function Course:absorbHit()
    if self.safeFor > 0 then return true end
    if not self.armored then return false end
    self.armored = false
    self.safeFor = 1.0
    self.blastTime = 0
    self.blastX, self.blastY = self.level.ball.ballCollider:getPosition()
    -- Thrown back the way it came
    local gx, gy = self.level.world:getGravity()
    local length = math.max(1, math.sqrt(gx * gx + gy * gy))
    self.level.ball.ballCollider:setLinearVelocity(-gx / length * 130, -gy / length * 130)
    Sfx.play("boom")
    return true
end

function Course:touchTrapdoor()
    self.trapdoorTimer = self.trapdoorTimer or 0
end

local TRAPDOOR_HOLDS = 0.6

function Course:movePatrols()
    for _, patrol in ipairs(self.patrols) do
        local span = patrol.to - patrol.from
        local along = (self.clock * patrol.speed) % (2 * span)
        patrol.forward = along < span
        patrol.x = patrol.from + (patrol.forward and along or 2 * span - along)
        patrol.collider.body:setPosition(patrol.x, patrol.y)
    end
end

function Course:update(dt)
    self.clock = self.clock + dt
    self.safeFor = math.max(0, self.safeFor - dt)
    if self.blastTime then
        self.blastTime = self.blastTime + dt
        if self.blastTime > 0.4 then self.blastTime = nil end
    end
    if self.trapdoorTimer then
        self.trapdoorTimer = self.trapdoorTimer + dt
        if self.trapdoorTimer >= TRAPDOOR_HOLDS and self.trapdoor.body:isActive() then
            self.trapdoor.body:setActive(false)
            Sfx.play("thud")
        end
    end
    self:movePatrols()
end

-- For rewinding
function Course:save()
    return { self.clock, self.cartTaken, self.armored, self.trapdoorTimer or false }
end

function Course:restore(saved)
    self.clock, self.cartTaken, self.armored = saved[1], saved[2], saved[3]
    self.trapdoorTimer = saved[4] or nil
    self.safeFor, self.blastTime = 0, nil
    self.trapdoor.body:setActive(not self.trapdoorTimer or self.trapdoorTimer < TRAPDOOR_HOLDS)
    self:movePatrols()
end

local function plank(x, y, w, h, angle, fill)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(angle)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", -w / 2 - 1, -h / 2 - 1, w + 2, h + 2)
    love.graphics.setColor(fill)
    love.graphics.rectangle("fill", -w / 2, -h / 2, w, h)
    love.graphics.setColor(1, 1, 1, 0.35)
    love.graphics.rectangle("fill", -w / 2, -h / 2, w, 2)
    love.graphics.pop()
end

local BRICK = { 0x9d / 255, 0x4e / 255, 0x3d / 255, 1 }
local IRON = { 0x59 / 255, 0x56 / 255, 0x52 / 255, 1 }
local WOOD = { 0xb5 / 255, 0x7c / 255, 0x5e / 255, 1 }

function Course:draw()
    for _, wall in ipairs(self.walls) do
        local x, y = wall.collider:getPosition()
        plank(x, y, wall.w, wall.h, wall.collider:getAngle(), BRICK)
    end

    local bx, by = self.bar:getPosition()
    plank(bx, by, BAR.length, BAR.height, self.bar:getAngle(), IRON)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.circle("fill", BAR.x, BAR.y, 4)

    if self.trapdoor.body:isActive() then
        local shake = self.trapdoorTimer and math.sin(self.trapdoorTimer * 60) or 0
        plank(TRAPDOOR[1] + shake, TRAPDOOR[2], TRAPDOOR[3], TRAPDOOR[4], 0, WOOD)
    end

    love.graphics.setColor(1, 1, 1, 1)
    for _, at in ipairs(SPIKES) do
        love.graphics.draw(self.spikeImage, at[1], at[2])
    end
    local frame = math.floor(love.timer.getTime() * 10) % 8
    local quad = love.graphics.newQuad(frame * 20, 0, 20, 20, self.fireImage:getDimensions())
    for _, at in ipairs(FIRES) do
        love.graphics.draw(self.fireImage, quad, at[1] - 10, at[2] - 12)
    end
    for _, patrol in ipairs(self.patrols) do
        local x = patrol.x or patrol.from
        love.graphics.draw(self.soldierImage, x, patrol.y - 13, 0, patrol.forward and 1 or -1, 1,
            self.soldierImage:getWidth() / 2, 0)
    end

    if not self.cartTaken then
        love.graphics.draw(self.cartImage, 192, 785, 0, 1, 1, 12, 8)
    end
end

-- Drawn after the ball: the cart it is riding, and the cart blowing up
function Course:drawOver()
    love.graphics.setColor(1, 1, 1, 1)
    local ball = self.level.ball
    if self.armored and not ball.exploded then
        local rotation = -self.level.cameraRotation
        love.graphics.draw(self.cartImage, ball.ballX, ball.ballY, rotation, 1, 1, 12, 3)
    end
    if self.blastTime then
        local frame = math.min(3, math.floor(self.blastTime * 10))
        local quad = love.graphics.newQuad(frame * 16, 0, 16, 16, self.blast:getDimensions())
        love.graphics.draw(self.blast, quad, self.blastX, self.blastY, 0, 2, 2, 8, 8)
    end
end

return Course
