local Level = require("Game.Levels.Level")
local BlastFortLevel = setmetatable({}, {__index = Level})
BlastFortLevel.__index = BlastFortLevel

local bf = require("Game/Libraries/breezefield-master")
local DEBUG = false

local StatefulObject = require("Game.Components.StatefulObject")
local InterpolationEnum = require("Game.Custom.InterpolationEnum")
local LoadScreen = require("Game.Levels.LoadScreen.LoadScreen")
local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")
local TrajectoryVisualization = require("Game.Components.TrajectoryVisualization")
local Ball = require("Game.Levels.NgocHoi.Ball")
local InputManager = require("Game.Input.InputManager")

function BlastFortLevel:load()

    print("Loading blast fort level!")
    BlastFortLevel.loadScreen = LoadScreen.new("Resources/Images/shared/paintings/Hoangho_gt.jpg")

    BlastFortLevel.loadScreen:reset()

    BlastFortLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 1 - waiting...")
        asyncWait(0.1)
        print("Dummy task 1 - done!")
    end, 20)

    BlastFortLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 2 - waiting...")
        asyncWait(0.15)
        print("Dummy task 2 - done!")
    end, 25)

    BlastFortLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 3 - waiting...")
        asyncWait(0.2)
        print("Dummy task 3 - done!")
    end, 30)

    BlastFortLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 4 - loading actual level...")
        asyncWait(0.2)
        print("Dummy task 4 - done!")
    end, 25)

    BlastFortLevel.loadScreen:start()

    BlastFortLevel.worldGravity = 250
    BlastFortLevel.world = bf.newWorld(0, BlastFortLevel.worldGravity, true)

    BlastFortLevel.timer = 0

    local WinScreenUI = require("Game.UI.WinScreenUI")
    BlastFortLevel.winScreen = WinScreenUI.new(function()
        local LevelEnum = require("Game.Levels.LevelEnum")
        local GameManager = require("Game.GameManager")
        local LevelList = require("Game.Levels.LevelList")
        GameManager:loadLevel(LevelList.next(LevelEnum.TowerBlastFort))
    end)
    local LostScreenUI = require("Game.UI.LostScreenUI")
    BlastFortLevel.lostScreen = LostScreenUI.new(function()
        local LevelEnum = require("Game.Levels.LevelEnum")
        local GameManager = require("Game.GameManager")
        GameManager:loadLevel(LevelEnum.TowerBlastFort)
    end)
    
    BlastFortLevel.isWon = false
    BlastFortLevel.isLost = false
    BlastFortLevel.winTimer = 0
    BlastFortLevel.winBannerTriggered = false
    BlastFortLevel.shakeTime = 0
    BlastFortLevel.shakeMagnitude = 0

    BlastFortLevel.controlBooleans = {}
    BlastFortLevel.controlBooleans.pulledTowerToPosition = false
    BlastFortLevel.controlBooleans.displayTrajectoryVisualization = false

    BlastFortLevel.intactSprite = love.graphics.newImage("Resources/Images/levels/BlastFort/CannonBlastFort.png")
    BlastFortLevel.intactSprite:setFilter("nearest", "nearest")
    BlastFortLevel.blownSprite = love.graphics.newImage("Resources/Images/levels/BlastFort/CannonBlownFort.png")
    BlastFortLevel.blownSprite:setFilter("nearest", "nearest")
    BlastFortLevel.fortStatefulObject = StatefulObject:new()
    BlastFortLevel.fortStatefulObject:addSprite(BlastFortLevel.intactSprite)
    BlastFortLevel.fortStatefulObject:addSprite(BlastFortLevel.blownSprite)
    BlastFortLevel.fortStatefulObject:setState(1)

    BlastFortLevel.frontTowerSprite = love.graphics.newImage("Resources/Images/levels/BlastFort/SmallTowerFront.png")
    BlastFortLevel.frontTowerSprite:setFilter("nearest", "nearest")
    BlastFortLevel.backTowerSprite = love.graphics.newImage("Resources/Images/levels/BlastFort/SmallTowerBack.png")
    BlastFortLevel.backTowerSprite:setFilter("nearest", "nearest")
    BlastFortLevel.towerFrontStatefulObject = StatefulObject:new()
    BlastFortLevel.towerFrontStatefulObject:addSprite(BlastFortLevel.frontTowerSprite)
    print("Set the first time")
    BlastFortLevel.towerFrontStatefulObject:setPosition(-100, 0, 1)
    BlastFortLevel.towerFrontStatefulObject:setState(1)
    BlastFortLevel.towerFrontStatefulObject:setInterpolation(InterpolationEnum.InterpolationTypeEnum.EaseCubic, InterpolationEnum.InterpolationDirection.InOut, 2, 1)
    BlastFortLevel.towerFrontStatefulObject:cloneState(1)
    BlastFortLevel.towerFrontStatefulObject:setPosition(0, 0, 2)
    BlastFortLevel.towerFrontStatefulObject:setInterpolation(InterpolationEnum.InterpolationTypeEnum.EaseCubic, InterpolationEnum.InterpolationDirection.InOut, 2, 1)
    BlastFortLevel.towerBackStatefulObject = StatefulObject:new()
    BlastFortLevel.towerBackStatefulObject:addSprite(BlastFortLevel.backTowerSprite)
    print("Set the first time")
    BlastFortLevel.towerBackStatefulObject:setPosition(-100, 0, 1)
    BlastFortLevel.towerBackStatefulObject:setState(1)
    BlastFortLevel.towerBackStatefulObject:setInterpolation(InterpolationEnum.InterpolationTypeEnum.EaseCubic, InterpolationEnum.InterpolationDirection.InOut, 2, 1)
    BlastFortLevel.towerBackStatefulObject:cloneState(1)
    BlastFortLevel.towerBackStatefulObject:setPosition(0, 0, 2)

    BlastFortLevel.LAUNCH_SPEED = 230
    BlastFortLevel.trajectoryVisualization = TrajectoryVisualization:new(38, 130, BlastFortLevel.LAUNCH_SPEED, math.rad(-30), BlastFortLevel.worldGravity)

    -- The enemy cannon on the near tower of the fort wall
    BlastFortLevel.targetSize = { centerX = 170, centerY = 140, width = 16, height = 14 }
    BlastFortLevel.targetCollider = BlastFortLevel.world:newCollider("Rectangle",
    { BlastFortLevel.targetSize.centerX, BlastFortLevel.targetSize.centerY, BlastFortLevel.targetSize.width, BlastFortLevel.targetSize.height})
    BlastFortLevel.targetCollider.body:setGravityScale(0)
    BlastFortLevel.targetCollider:setType("static")

    -- How big the explosion is comes from the stars won in Ball Drop: 1 small, 2 medium, 3 the whole camp
    local stars = require("Game.Progress").stars
    BlastFortLevel.blastSize = stars >= 5 and 3 or stars >= 3 and 2 or 1
    BlastFortLevel.blasts = {}
    BlastFortLevel.blastSheet = love.graphics.newImage("Resources/Images/shared/effects/explode_large.png")
    BlastFortLevel.blastSheet:setFilter("nearest", "nearest")
    BlastFortLevel.aimZone = BlastFortLevel:findZone()

    BlastFortLevel.cannonBall = Ball.new(BlastFortLevel.world, BlastFortLevel.LAUNCH_SPEED, function(duration, magnitude) end)
    BlastFortLevel.targetCollider.parent = BlastFortLevel
    function BlastFortLevel.targetCollider:enter(other, collision)
        if other.isBall then
            print("Target hit!")
            BlastFortLevel.fortStatefulObject:setState(2)
            other.parent.to_explode = true
            BlastFortLevel.fortStatefulObject:setState(2)
            BlastFortLevel.targetCollider:destroy()
            BlastFortLevel.controlBooleans.displayTrajectoryVisualization = false
            
            if not BlastFortLevel.isWon and not BlastFortLevel.isLost then
                BlastFortLevel.isWon = true
                BlastFortLevel:blowUp()
            end
        end
    end

    BlastFortLevel.groundCollider = BlastFortLevel.world:newCollider("Rectangle",
        {120, 180, 240, 5}
    )
    BlastFortLevel.groundCollider:setGravityScale(0)
    BlastFortLevel.groundCollider:setType("static")
    function BlastFortLevel.groundCollider:enter(other, collision)
        if other.isBall then
            print("Ball hit the ground")
            other.parent.to_explode = true
            BlastFortLevel:miss()
        end
    end
end

-- Where a shot at this angle (radians, negative is up) goes: whether it hits the cannon, and where it
-- would leave the screen
function BlastFortLevel:predict(angle)
    local target, radius, step = BlastFortLevel.targetSize, 5, 1 / 240
    local x, y = 38, 130
    local vx, vy = math.cos(angle) * BlastFortLevel.LAUNCH_SPEED, math.sin(angle) * BlastFortLevel.LAUNCH_SPEED
    local hit, stopped = false, false
    while x < BASE_W - 2 and y < BASE_H - 2 do
        vy = vy + BlastFortLevel.worldGravity * step
        x, y = x + vx * step, y + vy * step
        if not stopped then
            local dx = math.max(0, math.abs(x - target.centerX) - target.width / 2)
            local dy = math.max(0, math.abs(y - target.centerY) - target.height / 2)
            if dx * dx + dy * dy <= radius * radius then hit, stopped = true, true end
            if y >= 177.5 - radius then stopped = true end
        end
        if y < 2 or x < 2 then break end
    end
    return hit, math.min(x, BASE_W - 2), math.max(2, math.min(y, BASE_H - 2))
end

-- One mark on the screen edge for every half degree of aim, green where the shot would hit
function BlastFortLevel:findZone()
    local marks = {}
    for degrees = 0, 80, 0.5 do
        local hit, x, y = BlastFortLevel:predict(math.rad(-degrees))
        table.insert(marks, { degrees = degrees, hit = hit, x = x, y = y })
    end
    return marks
end

local GREEN, RED = { 0.2, 0.75, 0.3, 1 }, { 0.85, 0.2, 0.15, 1 }

function BlastFortLevel:drawZone()
    -- Green last, so it is not painted over where marks overlap
    for _, wanted in ipairs({ false, true }) do
        love.graphics.setColor(wanted and GREEN or RED)
        for _, mark in ipairs(BlastFortLevel.aimZone) do
            if mark.hit == wanted then
                love.graphics.rectangle("fill", mark.x - 2, mark.y - 2, 4, 4)
            end
        end
    end
    local angle = BlastFortLevel.trajectoryVisualization.launchAngle
    local hit, endX, endY = BlastFortLevel:predict(angle)
    love.graphics.setColor(hit and GREEN or RED)
    local vx, vy = math.cos(angle) * BlastFortLevel.LAUNCH_SPEED, math.sin(angle) * BlastFortLevel.LAUNCH_SPEED
    local t = 0.06
    while true do
        local x, y = 38 + vx * t, 130 + vy * t + 0.5 * BlastFortLevel.worldGravity * t * t
        if x > endX or y > endY + 1 or x > BASE_W or y > BASE_H then break end
        love.graphics.circle("fill", x, y, 1.5)
        t = t + 0.06
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- More stars, more and bigger explosions, spreading over the camp
function BlastFortLevel:blowUp()
    local size = BlastFortLevel.blastSize
    local places = {
        { 170, 140, 0 },
        { 188, 112, 0.15 }, { 182, 160, 0.25 },
        { 205, 100, 0.35 }, { 222, 125, 0.45 }, { 200, 150, 0.55 }, { 226, 82, 0.65 }, { 232, 150, 0.75 },
    }
    local count = ({ 1, 3, #places })[size]
    for i = 1, count do
        local at = places[i]
        table.insert(BlastFortLevel.blasts, { x = at[1], y = at[2], age = -at[3], scale = size })
    end
    BlastFortLevel.shakeTime = 0.3 * size
    BlastFortLevel.shakeMagnitude = 2 + size
    require("Game.Audio.Sfx").play("boom")
end

function BlastFortLevel:miss()
    BlastFortLevel.controlBooleans.displayTrajectoryVisualization = false

    if not BlastFortLevel.isWon and not BlastFortLevel.isLost then
        BlastFortLevel.isLost = true
        BlastFortLevel.lostScreen:trigger("You Missed!", "Retry")
    end
end

function BlastFortLevel:update(dt)
    if not BlastFortLevel.loadScreen:isDone() then
        BlastFortLevel.loadScreen:update(dt)
        return LevelEnum.Nothing
    end
    BlastFortLevel.timer = BlastFortLevel.timer + dt
    if BlastFortLevel.timer >= 1 and BlastFortLevel.controlBooleans.pulledTowerToPosition == false then
        BlastFortLevel.towerBackStatefulObject:setState(2)
        BlastFortLevel.towerFrontStatefulObject:setState(2)
        -- print("Moved!")
    end
    if BlastFortLevel.towerFrontStatefulObject:isLocatedAtIndexPosition(2) then 
        if BlastFortLevel.controlBooleans.pulledTowerToPosition == false then
            BlastFortLevel.controlBooleans.displayTrajectoryVisualization = true
        end
        BlastFortLevel.controlBooleans.pulledTowerToPosition = true
        
    end
    BlastFortLevel.towerBackStatefulObject:update(dt)
    BlastFortLevel.towerFrontStatefulObject:update(dt)
    BlastFortLevel.trajectoryVisualization:update(dt)
    BlastFortLevel.cannonBall:update(dt)

    if BlastFortLevel.controlBooleans.displayTrajectoryVisualization then
        if InputManager:isEventFKeyPressed() and BlastFortLevel.controlBooleans.pulledTowerToPosition then
            print("Fired cannonball!")
            BlastFortLevel.cannonBall:toss(38, 130, math.deg(-BlastFortLevel.trajectoryVisualization.launchAngle))
        end
    end

    BlastFortLevel.world:update(dt)

    for _, blast in ipairs(BlastFortLevel.blasts) do
        blast.age = blast.age + dt
    end

    -- A ball that flies past the fort never touches the ground, so it counts as a miss here
    local ball = BlastFortLevel.cannonBall
    if ball.collider and ball:getPosition() > BASE_W + ball.radius then
        ball:deactivate()
        BlastFortLevel:miss()
    end

    if BlastFortLevel.shakeTime > 0 then
        BlastFortLevel.shakeTime = BlastFortLevel.shakeTime - dt
    end

    if BlastFortLevel.isWon and not BlastFortLevel.winBannerTriggered then
        BlastFortLevel.winTimer = BlastFortLevel.winTimer + dt
        if BlastFortLevel.winTimer >= 1.0 then
            BlastFortLevel.winScreen:trigger("You Won!", "Next Level")
            BlastFortLevel.winBannerTriggered = true
        end
    end

    if BlastFortLevel.winScreen then BlastFortLevel.winScreen:update(dt) end
    if BlastFortLevel.lostScreen then BlastFortLevel.lostScreen:update(dt) end

    return LevelEnum.Nothing
end

function BlastFortLevel:draw(windowWidth, windowHeight)
    if not BlastFortLevel.loadScreen:isDone() then
        BlastFortLevel.loadScreen:draw()
        return
    end

    love.graphics.push()
    local scale, fontScale, offsetX, offsetY, offsetXCameraMode, offsetYCameraMode = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
    
    local shakeX, shakeY = 0, 0
    if BlastFortLevel.shakeTime > 0 then
        shakeX = (math.random() * 2 - 1) * BlastFortLevel.shakeMagnitude
        shakeY = (math.random() * 2 - 1) * BlastFortLevel.shakeMagnitude
    end
    
    love.graphics.translate(offsetX + shakeX * scale, offsetY + shakeY * scale)
    love.graphics.scale(scale, scale)

    BlastFortLevel.fortStatefulObject:draw(0, 0)
    BlastFortLevel.towerBackStatefulObject:drawAutonomously()
    BlastFortLevel.towerFrontStatefulObject:drawAutonomously()
    if BlastFortLevel.controlBooleans.displayTrajectoryVisualization then 
        BlastFortLevel:drawZone()
    end
    BlastFortLevel.cannonBall:draw()
    for _, blast in ipairs(BlastFortLevel.blasts) do
        if blast.age >= 0 and blast.age < 0.6 then
            local quad = love.graphics.newQuad(math.min(3, math.floor(blast.age / 0.15)) * 32, 0, 32, 32,
                BlastFortLevel.blastSheet:getDimensions())
            love.graphics.draw(BlastFortLevel.blastSheet, quad, blast.x, blast.y, 0, blast.scale, blast.scale, 16, 16)
        end
    end
    love.graphics.pop()
    
    if BlastFortLevel.winScreen then 
        love.graphics.push()
        love.graphics.origin()
        love.graphics.translate(offsetX, offsetY)
        love.graphics.scale(scale, scale)
        BlastFortLevel.winScreen:draw(scale, fontScale, offsetX, offsetY) 
        love.graphics.pop()
    end
    if BlastFortLevel.lostScreen then 
        love.graphics.push()
        love.graphics.origin()
        love.graphics.translate(offsetX, offsetY)
        love.graphics.scale(scale, scale)
        BlastFortLevel.lostScreen:draw(scale, fontScale, offsetX, offsetY) 
        love.graphics.pop()
    end
end

function BlastFortLevel:unload()
end

return BlastFortLevel
