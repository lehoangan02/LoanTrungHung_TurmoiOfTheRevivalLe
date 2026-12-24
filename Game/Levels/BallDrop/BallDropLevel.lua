local Level = require "Game.Levels.Level"
local BallClass = require "Game.Levels.BallDrop.Ball"
local BallDropLevel = setmetatable({}, {__index = Level})
BallDropLevel.__index = BallDropLevel

local LoadScreen = require "Game.Levels.LoadScreen.LoadScreen"
local TiledUtils = require "Game.Custom.TiledUtility"
local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")
local Blocker = require "Game.Levels.BallDrop.Blocker"
local Lever = require "Game.Levels.BallDrop.Lever"
local Rewind = require "Game.Levels.BallDrop.Rewind"

function BallDropLevel:load()

    BallDropLevel.loadScreen = LoadScreen.new("Resources/Images/White_tiger_Hang_Trong.jpg")
    BallDropLevel.loadScreen:reset()

    BallDropLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 1 - waiting...")
        asyncWait(0.1)
        print("Dummy task 1 - done!")
    end, 20)

    BallDropLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 2 - waiting...")
        asyncWait(0.15)
        print("Dummy task 2 - done!")
    end, 25)

    BallDropLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 3 - waiting...")
        asyncWait(0.2)
        print("Dummy task 3 - done!")
    end, 30)

    BallDropLevel.loadScreen:addTask(function(asyncWait)
        print("Dummy task 4 - loading actual level...")
        asyncWait(0.2)
        print("Dummy task 4 - done!")
    end, 25)

    BallDropLevel.loadScreen:start()

    local sti = require "Game/Libraries/sti"
    BallDropLevel.gameMap = sti("Game/Maps/testMap.lua")
    local musicManager = require("Game.Music.MusicManager")
    local MusicEnum = require("Game.Music.MusicEnum")
    
    BallDropLevel.ballMoveSpeed = 100
    BallDropLevel.worldRotateSpeed = 1.5
    BallDropLevel.cameraX = 60
    BallDropLevel.cameraY = 300
    BallDropLevel.currentZoom = 1.0
    BallDropLevel.zoomSpeed = 0.15
    
    local camera = require("Game.Libraries.camera")
    BallDropLevel.cam = camera()
    
    local bf = require("Game/Libraries/breezefield-master")
    BallDropLevel.worldGravity = 200
    BallDropLevel.world = bf.newWorld(0, BallDropLevel.worldGravity, false)
    
    BallDropLevel.CATEGORY_BALL = 1
    BallDropLevel.CATEGORY_ENEMIES = 2
    BallDropLevel.CATEGORY_STARS = 3
    BallDropLevel.CATEGORY_WALLS = 4
    
    BallDropLevel.worldRotation = 0
    BallDropLevel.cameraRotation = 0
    BallDropLevel.rotationSharpness = 12
    
    BallDropLevel.walls = {}
    BallDropLevel.magnets = {}
    
    BallDropLevel.enemies = {}
    if BallDropLevel.gameMap.layers["EnemiesCollidable"] then
        for i, obj in pairs(BallDropLevel.gameMap.layers["EnemiesCollidable"].objects) do
            local enemy = BallDropLevel.world:newCollider("Rectangle", {obj.x + obj.width/2, obj.y + obj.height/2, obj.width, obj.height})
            enemy:setType("static")
            enemy.fixture:setCategory(BallDropLevel.CATEGORY_ENEMIES)
            enemy.isEnemy = true
            table.insert(BallDropLevel.enemies, enemy)
        end
    end

    BallDropLevel.blocker = Blocker.new(BallDropLevel.world, BallDropLevel.gameMap, "Blocker", "BlockerCollidable", 1)

    BallDropLevel.starColliders = {}
    BallDropLevel.starOrder = {}
    if BallDropLevel.gameMap.layers["Stars"] then
        for i, obj in pairs(BallDropLevel.gameMap.layers["Stars"].objects) do
            BallDropLevel:addStarCollider(obj)
        end
    end
    BallDropLevel.starActivateAnimation = require("Game.Levels.StarAnimation").new()
    
    BallDropLevel.starsCollected = 0
    BallDropLevel.loneStarImage = love.graphics.newImage("Resources/Images/lone_star.png")
    BallDropLevel.loneStarImage:setFilter("nearest", "nearest")
    
    BallDropLevel.starTrails = {}
    BallDropLevel.starTrailImage = love.graphics.newImage("Resources/Images/star1_horizontal.png")
    BallDropLevel.starTrailImage:setFilter("nearest", "nearest")

    BallDropLevel.ball = BallClass.new(BallDropLevel.world, BallDropLevel.cameraX, BallDropLevel.cameraY)

    local Hinge = require "Game.Levels.BallDrop.Hinge"
    BallDropLevel.hinge1 = Hinge.new(BallDropLevel.world, BallDropLevel.gameMap, "Hinge", 1, 2, 10000, 140, 0.8)
    BallDropLevel.hinge2 = Hinge.new(BallDropLevel.world, BallDropLevel.gameMap, "Hinge", 3, 4, 15000, 200, 0.7)
    BallDropLevel.hinge3 = Hinge.new(BallDropLevel.world, BallDropLevel.gameMap, "Hinge", 5, 6, 15000, 200, 0.7)
    BallDropLevel.hinge4 = Hinge.new(BallDropLevel.world, BallDropLevel.gameMap, "Hinge", 7, 8, 15000, 200, 0.7)

    BallDropLevel.lever1 = Lever.new(
        BallDropLevel.world,
        53,
        1296,
        30,
        6,
        math.rad(-20),
        math.rad(-20),
        math.rad(45),
        "left"
    )

    BallDropLevel.spikeBlockImage = love.graphics.newImage("Resources/Images/SpikeBlock.png")
    BallDropLevel.spikeBlockImage:setFilter("nearest", "nearest")
    local spikeBlockWidth = BallDropLevel.spikeBlockImage:getWidth()
    local spikeBlockHeight = BallDropLevel.spikeBlockImage:getHeight()
    BallDropLevel.spikeBlockInitPosition = {x = 125, y = 1295}
    BallDropLevel.spikeBlockCollider = BallDropLevel.world:newCollider("Rectangle", {BallDropLevel.spikeBlockInitPosition.x, BallDropLevel.spikeBlockInitPosition.y, spikeBlockWidth, spikeBlockHeight})
    BallDropLevel.spikeBlockCollider:setType("dynamic")
    BallDropLevel.spikeBlockCollider.fixture:setFriction(0)
    BallDropLevel.spikeBlockCollider.isEnemy = true

    if BallDropLevel.gameMap.layers["StaticCollidable"] then
        for i, obj in pairs(BallDropLevel.gameMap.layers["StaticCollidable"].objects) do
            local wall = BallDropLevel.world:newCollider("Rectangle", {obj.x + obj.width/2, obj.y + obj.height/2, obj.width, obj.height})
            wall:setType("static")
            wall.fixture:setCategory(BallDropLevel.CATEGORY_WALLS)
            
            if obj.properties and obj.properties["isMagnetBlock"] then
                print("Found magnet block at " .. obj.x .. ", " .. obj.y)
                table.insert(BallDropLevel.magnets, wall)
            end
            
            table.insert(BallDropLevel.walls, wall)
        end
    end

    BallDropLevel.successY = 1720
    BallDropLevel.success = false
    BallDropLevel.timeToLinger = 1.0

    local LostScreenUI = require("Game.UI.LostScreenUI")
    BallDropLevel.lostScreen = LostScreenUI.new(function()
        local GameManager = require("Game.GameManager")
        local LevelEnum = require("Game.Levels.LevelEnum")
        GameManager:loadLevel(LevelEnum.BallDrop)
    end)
    BallDropLevel.isLost = false

    BallDropLevel.rewind = Rewind.new(BallDropLevel, {
        BallDropLevel.ball.ballCollider,
        BallDropLevel.hinge1.leafCollider,
        BallDropLevel.hinge2.leafCollider,
        BallDropLevel.hinge3.leafCollider,
        BallDropLevel.hinge4.leafCollider,
        BallDropLevel.blocker.blocker,
        BallDropLevel.lever1.lever,
        BallDropLevel.lever1.spike,
        BallDropLevel.spikeBlockCollider,
    })
    
    print("Total magnets found: " .. #BallDropLevel.magnets)
    print("Spike block starts at: " .. BallDropLevel.spikeBlockInitPosition.x .. ", " .. BallDropLevel.spikeBlockInitPosition.y)

end

function BallDropLevel:addStarCollider(obj)
    local star = BallDropLevel.world:newCollider("Rectangle", {obj.x + obj.width/2, obj.y + obj.height/2, obj.width, obj.height})
    star:setType("static")
    star.fixture:setCategory(BallDropLevel.CATEGORY_STARS)
    star.fixture:setSensor(true) 
    star.tiledObject = obj
    star.isStar = true
    BallDropLevel.starColliders[obj] = star
end

local function takeStar(obj)
    local objects = BallDropLevel.gameMap.layers["Stars"].objects
    for i, other in ipairs(objects) do
        if other == obj then
            table.remove(objects, i)
            break
        end
    end
    BallDropLevel.starColliders[obj]:destroy()
    BallDropLevel.starColliders[obj] = nil
end

function BallDropLevel:collectStar(obj)
    takeStar(obj)
    BallDropLevel.starsCollected = BallDropLevel.starsCollected + 1
    BallDropLevel.starOrder[BallDropLevel.starsCollected] = obj
end

-- For rewinding: put stars back, or take them again, until `count` are collected
function BallDropLevel:setStarsCollected(count)
    if BallDropLevel.starsCollected > count then
        BallDropLevel.starTrails = {}
        BallDropLevel.starActivateAnimation.jobList = {}
    end
    while BallDropLevel.starsCollected > count do
        local obj = BallDropLevel.starOrder[BallDropLevel.starsCollected]
        table.insert(BallDropLevel.gameMap.layers["Stars"].objects, obj)
        BallDropLevel:addStarCollider(obj)
        BallDropLevel.starsCollected = BallDropLevel.starsCollected - 1
    end
    while BallDropLevel.starsCollected < count do
        BallDropLevel.starsCollected = BallDropLevel.starsCollected + 1
        takeStar(BallDropLevel.starOrder[BallDropLevel.starsCollected])
    end
end

local function getDistanceToSegment(px, py, x1, y1, x2, y2)
    local l2 = (x1 - x2)^2 + (y1 - y2)^2
    if l2 == 0 then 
        return math.sqrt((px - x1)^2 + (py - y1)^2), x1, y1 
    end
    local t = math.max(0, math.min(1, ((px - x1) * (x2 - x1) + (py - y1) * (y2 - y1)) / l2))
    local projX = x1 + t * (x2 - x1)
    local projY = y1 + t * (y2 - y1)
    return math.sqrt((px - projX)^2 + (py - projY)^2), projX, projY
end

function BallDropLevel:applyMagneticForces(dt)
    local strength = 20000000
    local minDistance = 10 
    local sx, sy = BallDropLevel.spikeBlockCollider:getPosition()

    for i, magnet in ipairs(BallDropLevel.magnets) do
        local mx, my = magnet:getPosition()
        local dx, dy = mx - sx, my - sy
        local distSq = dx*dx + dy*dy
        local dist = math.sqrt(distSq)
        
        if distSq > (minDistance * minDistance) then
            local forceMag = strength / (distSq * dist)
            local fx = (dx / dist) * forceMag
            local fy = (dy / dist) * forceMag
            
            BallDropLevel.spikeBlockCollider:applyForce(fx, fy)
            
            -- Debug output (only occasionally to avoid spam)
            if love.timer.getTime() % 1.0 < dt then
                print(string.format("Magnet %d: dist=%.1f, force=(%.1f, %.1f)", i, dist, fx, fy))
            end
        end
    end
end

function BallDropLevel:update(dt)

    if not BallDropLevel.loadScreen:isDone() then
        BallDropLevel.loadScreen:update(dt)
        return -1
    end

    if BallDropLevel:isStopped() then
        BallDropLevel:updateStopped(dt)
        return LevelEnum.Nothing
    end

    BallDropLevel:adjustGravity()
    BallDropLevel:applyMagneticForces(dt)

    BallDropLevel.gameMap:update(dt)
    BallDropLevel.world:update(dt)
    
    
    BallDropLevel.ball:update(dt, BallDropLevel.world)
    BallDropLevel.hinge1:update(dt)
    BallDropLevel.hinge2:update(dt)
    BallDropLevel.hinge3:update(dt)
    BallDropLevel.hinge4:update(dt)

    InputManager = require("Game.Input.InputManager")
    if InputManager:isEventFKeyPressed() and not BallDropLevel.ball.exploded then
        BallDropLevel.ball:explode()
    end

    BallDropLevel.starActivateAnimation:update(dt)
    
    local GameManager = require("Game.GameManager")
    local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")
    local scale, fontScale, offsetX, offsetY = ResizeWindowTransform.getTransform(GameManager.windowWidth, GameManager.windowHeight, BASE_W, BASE_H)
    
    local targetX = offsetX + 10 * scale + (BallDropLevel.loneStarImage:getWidth() * scale) / 2
    local targetY = offsetY + 10 * scale + (BallDropLevel.loneStarImage:getHeight() * scale) / 2

    for i = #BallDropLevel.starTrails, 1, -1 do
        local trail = BallDropLevel.starTrails[i]
        
        if trail.progress < 1 then
            trail.progress = trail.progress + dt * 1.5
            if trail.progress > 1 then trail.progress = 1 end
            
            local t = trail.progress
            t = t * t * (3 - 2 * t) -- smoothstep
            
            trail.currentX = trail.startX + (targetX - trail.startX) * t
            trail.currentY = trail.startY + (targetY - trail.startY) * t
            
            table.insert(trail.traces, {
                x = trail.currentX,
                y = trail.currentY,
                life = 1.0
            })
        end
        
        trail.anim:update(dt)
        
        for j = #trail.traces, 1, -1 do
            local trace = trail.traces[j]
            trace.life = trace.life - dt * 3
            if trace.life <= 0 then
                table.remove(trail.traces, j)
            end
        end
        
        if trail.progress >= 1 and #trail.traces == 0 then
            table.remove(BallDropLevel.starTrails, i)
        end
    end

    BallDropLevel:controlEnvironment(dt)

    local angleGap = BallDropLevel.worldRotation - BallDropLevel.cameraRotation
    local angleCamStep = angleGap * dt * BallDropLevel.rotationSharpness
    BallDropLevel.cam:rotate(angleCamStep)
    BallDropLevel.cameraRotation = BallDropLevel.cameraRotation + angleCamStep

    BallDropLevel:trackBall(dt)

    BallDropLevel.blocker:update(dt)
    BallDropLevel.lever1:update(dt)

    if not BallDropLevel.blocker.isWireCut and BallDropLevel.lever1.spike then
        local sx, sy = BallDropLevel.lever1.spike:getPosition()
        local wx1, wy1 = BallDropLevel.blocker.wireAnchorX, BallDropLevel.blocker.wireAnchorY
        
        local bx, by = BallDropLevel.blocker.blocker:getPosition()
        local wx2 = bx - (BallDropLevel.blocker.obj.width / 2)
        local wy2 = by

        local dist, projX, projY = getDistanceToSegment(sx, sy, wx1, wy1, wx2, wy2)
        
        if dist < 15 then
            BallDropLevel.blocker:cutWire(projX, projY)
        end
    end

    if BallDropLevel.ball.ballY > BallDropLevel.successY then
        BallDropLevel.success = true
    end

    if BallDropLevel.success then
        BallDropLevel.timeToLinger = BallDropLevel.timeToLinger - dt
        if BallDropLevel.timeToLinger <= 0 then
            return LevelEnum.SoldierLoadCannon
        end
    end

    if not BallDropLevel.ball.exploded then
        BallDropLevel.rewind:record(dt)
    end

    return LevelEnum.Nothing
end

-- After an explosion nothing moves until the player winds time back or leaves
function BallDropLevel:isStopped()
    if BallDropLevel.success then return false end
    return BallDropLevel.ball.exploded or BallDropLevel.rewind.active or BallDropLevel.isLost
end

function BallDropLevel:updateStopped(dt)
    local InputManager = require("Game.Input.InputManager")
    local rewind = BallDropLevel.rewind
    if BallDropLevel.isLost then
        BallDropLevel.lostScreen:update(dt)
    elseif rewind.active then
        if InputManager:isEventDownKeyPressed() then
            rewind.active = false
            BallDropLevel.isLost = true
            BallDropLevel.lostScreen:trigger("You Lost!", "Retry")
        else
            rewind:update()
        end
    else
        BallDropLevel.ball.explodeAnimation:update(dt)
        if BallDropLevel.ball.explodeAnimation.status == 'paused' then
            rewind:begin()
        end
    end
end

function BallDropLevel:adjustGravity()
    local gx = BallDropLevel.worldGravity * math.sin(BallDropLevel.worldRotation)
    local gy = BallDropLevel.worldGravity * math.cos(BallDropLevel.worldRotation)
    BallDropLevel.world:setGravity(gx, gy)
end

function BallDropLevel:trackBall(dt)
    if not BallDropLevel.success then
        local lookAhead = 30
        local upperThres = 40
        local lowerThres = -40
        local targetY
        local deltaY = BallDropLevel.ball.ballY - BallDropLevel.cameraY
        local lookAheadStrength = 0.8
        local localLookStrengthY = 0.5

        if (deltaY > upperThres) then
            targetY = BallDropLevel.ball.ballY + lookAhead
            BallDropLevel.cameraY = BallDropLevel.cameraY + (targetY - BallDropLevel.cameraY) * dt * lookAheadStrength
        elseif (deltaY < lowerThres) then
            targetY = BallDropLevel.ball.ballY - lookAhead / 2
            BallDropLevel.cameraY = BallDropLevel.cameraY + (targetY - BallDropLevel.cameraY) * dt * lookAheadStrength
        else 
            targetY = BallDropLevel.ball.ballY
            BallDropLevel.cameraY = BallDropLevel.cameraY + (targetY - BallDropLevel.cameraY) * dt * localLookStrengthY
        end

        local localLookStrengthX = 0.1
        local targetX = BallDropLevel.ball.ballX * 0.4 + 120 * 0.6
        BallDropLevel.cameraX = BallDropLevel.cameraX + (targetX - BallDropLevel.cameraX) * dt * localLookStrengthX
        
        local desiredZoom = 1.0
        if BallDropLevel.ball.ballX < 60 or BallDropLevel.ball.ballX > 180 then
            desiredZoom = 1.1
        end

        BallDropLevel.currentZoom = BallDropLevel.currentZoom + (desiredZoom - BallDropLevel.currentZoom) * dt * BallDropLevel.zoomSpeed
        BallDropLevel.cam:zoomTo(BallDropLevel.currentZoom)
        BallDropLevel.cam:lookAt(BallDropLevel.cameraX, BallDropLevel.cameraY)
    else 
        local targetX = 120
        local targetY = BallDropLevel.successY
        BallDropLevel.cameraX = BallDropLevel.cameraX + (targetX - BallDropLevel.cameraX) * dt * 0.5
        BallDropLevel.cameraY = BallDropLevel.cameraY + (targetY - BallDropLevel.cameraY) * dt * 0.5
        BallDropLevel.cam:lookAt(BallDropLevel.cameraX, BallDropLevel.cameraY)
    end
end

function BallDropLevel:controlEnvironment(dt)
    if not BallDropLevel.success and not BallDropLevel.isLost then
        InputManager = require("Game.Input.InputManager")
        if InputManager:isRightRudderPressed() then
            BallDropLevel.worldRotation = BallDropLevel.worldRotation + dt * BallDropLevel.worldRotateSpeed
        elseif InputManager:isLeftRudderPressed() then
            BallDropLevel.worldRotation = BallDropLevel.worldRotation - dt * BallDropLevel.worldRotateSpeed
        end
        
        local crankVal = InputManager:getCrankValue()
        BallDropLevel.worldRotation = BallDropLevel.worldRotation + crankVal * BallDropLevel.worldRotateSpeed
    else 
        local targetRotation = 0
        local angleDiff = targetRotation - BallDropLevel.worldRotation
        
        while angleDiff > math.pi do angleDiff = angleDiff - 2 * math.pi end
        while angleDiff < -math.pi do angleDiff = angleDiff + 2 * math.pi end
        
        BallDropLevel.worldRotation = BallDropLevel.worldRotation + angleDiff * dt * BallDropLevel.worldRotateSpeed
    end     
end

function BallDropLevel:draw(windowWidth, windowHeight)
    if not BallDropLevel.loadScreen:isDone() then
        BallDropLevel.loadScreen:draw()
        return
    end

    love.graphics.push()
    love.graphics.clear(176/255, 174/255, 167/255, 1)
    local scale, fontScale, offsetX, offsetY, offsetXCameraMode, offsetYCameraMode = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
    love.graphics.translate(offsetXCameraMode, offsetYCameraMode)
    love.graphics.scale(scale, scale)
    
    
    BallDropLevel.cam:attach()
        local layers = BallDropLevel.gameMap.layers
        if layers["Background"] then BallDropLevel.gameMap:drawLayer(layers["Background"]) end
        if layers["Wall"] then BallDropLevel.gameMap:drawLayer(layers["Wall"]) end
        if layers["NonCollidable"] then BallDropLevel.gameMap:drawLayer(layers["NonCollidable"]) end
        if layers["Enemies"] then BallDropLevel.gameMap:drawLayer(layers["Enemies"]) end
        if layers["Magnetic"] then BallDropLevel.gameMap:drawLayer(layers["Magnetic"]) end
        
        TiledUtils.drawTileObjectLayer(BallDropLevel.gameMap, "Stars", love.timer.getTime())
        BallDropLevel.hinge1:draw()
        BallDropLevel.hinge2:draw()
        BallDropLevel.hinge3:draw()
        BallDropLevel.hinge4:draw()
        BallDropLevel.starActivateAnimation:draw()
        
        BallDropLevel.world:draw() 
        if BallDropLevel.ball.ballY < BallDropLevel.successY + 100 then
            BallDropLevel.ball:draw()
        end
        local spikeBlockX, spikeBlockY = BallDropLevel.spikeBlockCollider:getPosition()
        love.graphics.draw(
            BallDropLevel.spikeBlockImage,
            spikeBlockX, spikeBlockY,
            BallDropLevel.spikeBlockCollider.body:getAngle(),
            1, 1,
            BallDropLevel.spikeBlockImage:getWidth() / 2, BallDropLevel.spikeBlockImage:getHeight() / 2
        )
        love.graphics.setColor(1, 1, 1, 1)

        BallDropLevel.lever1:draw()
        BallDropLevel.blocker:draw()
    BallDropLevel.cam:detach()

    love.graphics.push()
    love.graphics.origin()
    
    local FontLoader = require("Game.Fonts.FontLoader")
    local fontLoader = FontLoader:getInstance()
    local previousFont = love.graphics.getFont()
    local fontSize = math.max(1, math.floor(12 * fontScale))
    local font = fontLoader:loadFont("Geo", fontSize)
    love.graphics.setFont(font)
    
    -- FPS Counter on the right
    love.graphics.setColor(0, 0, 0, 1)
    local fpsText = "FPS: " .. tostring(love.timer.getFPS())
    local gameWidth = BASE_W * scale
    local textWidth = font:getWidth(fpsText)
    love.graphics.print(fpsText, math.floor(offsetX + gameWidth - textWidth - 10 * scale), math.floor(offsetY + 10 * scale))
    
    -- Star Counter on the left
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(BallDropLevel.loneStarImage, math.floor(offsetX + 10 * scale), math.floor(offsetY + 10 * scale), 0, scale, scale)
    
    love.graphics.setColor(0, 0, 0, 1)
    local textX = offsetX + 10 * scale + (BallDropLevel.loneStarImage:getWidth() * scale) + 5 * scale
    local textY = offsetY + 10 * scale + (BallDropLevel.loneStarImage:getHeight() * scale / 2) - font:getHeight() / 2
    love.graphics.print(tostring(BallDropLevel.starsCollected), math.floor(textX), math.floor(textY))
    
    love.graphics.setFont(previousFont)
    
    -- Draw star trails (with traces)
    for _, trail in ipairs(BallDropLevel.starTrails) do
        for _, trace in ipairs(trail.traces) do
            love.graphics.setColor(1, 1, 1, trace.life)
            -- scale is 0.5 times the window scale times trace life
            trail.anim:draw(BallDropLevel.starTrailImage, trace.x, trace.y, 0, 0.5 * scale * trace.life, 0.5 * scale * trace.life, 8, 8)
        end
        -- Draw the leading star
        if trail.progress < 1 then
            love.graphics.setColor(1, 1, 1, 1)
            trail.anim:draw(BallDropLevel.starTrailImage, trail.currentX, trail.currentY, 0, 0.5 * scale, 0.5 * scale, 8, 8)
        end
    end
    
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.pop()
    love.graphics.pop()
    
    if BallDropLevel.rewind.active then
        BallDropLevel.rewind:draw(scale, offsetX, offsetY)
    end

    if BallDropLevel.isLost and BallDropLevel.lostScreen then
        love.graphics.push()
        love.graphics.origin()
        love.graphics.translate(offsetX, offsetY)
        love.graphics.scale(scale, scale)
        BallDropLevel.lostScreen:draw(scale, fontScale, offsetX, offsetY)
        love.graphics.pop()
    end
end

function BallDropLevel:unload()
end

return BallDropLevel