local Level = require("Game.Levels.Level")
local NgocHoi = setmetatable({}, Level)
NgocHoi.__index = NgocHoi

local anim8 = require "Game/Libraries/anim8"

local FontLoader = require("Game.Fonts.FontLoader")
local InputManager = require("Game.Input.InputManager")
local SiegeTower = require("Game.Levels.NgocHoi.SiegeTower")
local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")

function NgocHoi:shake(duration, magnitude)
    NgocHoi.shakeDuration = duration
    NgocHoi.shakeTime = duration
    NgocHoi.shakeMagnitude = magnitude
end

function NgocHoi:load()

    local bf = require("Game/Libraries/breezefield-master")
    NgocHoi.worldGravity = 250
    NgocHoi.world = bf.newWorld(0, NgocHoi.worldGravity, false)

    NgocHoi.TitleTime = 2.5
    NgocHoi.TitleAlpha = 1
    NgocHoi.FadeSpeed = 0.9
    NgocHoi.TitleTimer = 0

    NgocHoi.cameraX = 120
    NgocHoi.cameraY = -65
    NgocHoi.zoomTime = nil -- seconds into the closing zoom on the man at the top of the tower
    local camera = require("Game.Libraries.camera")
    NgocHoi.cam = camera()
    NgocHoi.cam:lookAt(NgocHoi.cameraX, NgocHoi.cameraY)

    NgocHoi.siege_tower_positionX = 100
    NgocHoi.siege_tower_positionY = 70
    NgocHoi.siege_tower = SiegeTower:new(NgocHoi.world, NgocHoi.siege_tower_positionX, NgocHoi.siege_tower_positionY, function(duration, magnitude) NgocHoi:shake(duration, magnitude) end)


    NgocHoi.straw_straight = love.graphics.newImage("Resources/Images/levels/NgocHoi/Straw_straight.png")
    NgocHoi.straw_straight:setFilter("nearest", "nearest")

    NgocHoi.strawTimers = {0, 0, 0}
    NgocHoi.strawIntervals = {0.8, 1.3, 1.9}
    NgocHoi.strawOffsets = {0, 0, 0}

    NgocHoi.ground = love.graphics.newImage("Resources/Images/levels/NgocHoi/Ground.png")
    NgocHoi.ground:setFilter("nearest", "nearest")

    local topR, topG, topB = 0x6f/255, 0x93/255, 0xc4/255
    local botR, botG, botB = 0xbd/255, 0x9c/255, 0x9c/255
    local skyVertices = {
        { -1000, -500, 0, 0, topR, topG, topB, 1 },
        {  1000, -500, 0, 0, topR, topG, topB, 1 },
        {  1000,  204, 0, 0, botR, botG, botB, 1 },
        { -1000,  204, 0, 0, botR, botG, botB, 1 },
    }
    NgocHoi.skyMesh = love.graphics.newMesh(skyVertices, "fan", "static")

    NgocHoi.cloudImage = love.graphics.newImage("Resources/Images/levels/NgocHoi/nuvem.png")
    NgocHoi.cloudImage:setFilter("nearest", "nearest")
    NgocHoi.clouds = {
        {x = 20, y = -140, speed = 8},
        {x = 120, y = -120, speed = 12},
        {x = 210, y = -160, speed = 10},
        {x = -40, y = -110, speed = 6},
        {x = 280, y = -150, speed = 15}
    }

    NgocHoi.soldier_spritesheet = love.graphics.newImage("Resources/Images/levels/NgocHoi/Soldier-24-sprite-sheet.png")
    NgocHoi.soldier_spritesheet:setFilter("nearest", "nearest")
    NgocHoi.soldier_grid = anim8.newGrid(24, 37, NgocHoi.soldier_spritesheet:getWidth(), NgocHoi.soldier_spritesheet:getHeight())
    NgocHoi.soldier_animations = {}

    for i = 1, 3 do
        local anim = anim8.newAnimation(
            NgocHoi.soldier_grid('1-12', 1),
            0.2
        )
        anim:gotoFrame((i - 1) * 4 + 1)
        NgocHoi.soldier_animations[i] = anim
    end

    NgocHoi.bullet_spritesheet = love.graphics.newImage("Resources/Images/levels/NgocHoi/Bullet.png")
    NgocHoi.bullet_spritesheet:setFilter("nearest", "nearest")
    NgocHoi.bullet_grid = anim8.newGrid(50, 9, NgocHoi.bullet_spritesheet:getWidth(), NgocHoi.bullet_spritesheet:getHeight())
    NgocHoi.bullet_animation = anim8.newAnimation(NgocHoi.bullet_grid('1-3', 1), 0.1, 'pauseAtEnd')
    NgocHoi.bullet_animation:pause()
    NgocHoi.bulletX = NgocHoi.siege_tower_positionX + 85
    NgocHoi.bulletY = NgocHoi.siege_tower_positionY + 45
    NgocHoi.TimeBullet1 = 6
    NgocHoi.Bullet1Fired = false
    NgocHoi.TimeBullet2 = 7
    NgocHoi.Bullet2Fired = false
    NgocHoi.TimeBullet3 = 7.5
    NgocHoi.Bullet3Fired = false
    NgocHoi.BulletTimer = 0

    NgocHoi.missed_bullet_spritesheet = love.graphics.newImage("Resources/Images/levels/NgocHoi/Missed_bullet.png")
    NgocHoi.missed_bullet_spritesheet:setFilter("nearest", "nearest")
    NgocHoi.missed_bullet_grid = anim8.newGrid(240, 3, NgocHoi.missed_bullet_spritesheet:getWidth(), NgocHoi.missed_bullet_spritesheet:getHeight())
    NgocHoi.missed_bullet_animation = anim8.newAnimation(NgocHoi.missed_bullet_grid('1-3', 1), 0.1, 'pauseAtEnd')
    NgocHoi.missed_bullet_animation:pause()
    NgocHoi.missed_bulletX = 0
    NgocHoi.missed_bulletY = 120
    NgocHoi.missed_bullet_fired = false
    NgocHoi.Time_missed_bullet = 8.5

    NgocHoi.groundWidth = NgocHoi.ground:getWidth()
    NgocHoi.groundPositionX = 0
    NgocHoi.groundPositionY = 200

    NgocHoi.shakeTime = 0
    NgocHoi.shakeDuration = 0
    NgocHoi.shakeMagnitude = 0
    NgocHoi.shakeX = 0
    NgocHoi.shakeY = 0

    local Ball = require("Game.Levels.NgocHoi.Ball")
    NgocHoi.cannonBall1 = Ball.new(NgocHoi.world, -230, function(duration, magnitude) NgocHoi:shake(duration, magnitude) end)
    NgocHoi.cannonBall1Fired = false
    NgocHoi.TimeCannon1 = 9.0

    NgocHoi.cannonBall2 = Ball.new(NgocHoi.world, -220, function(duration, magnitude) NgocHoi:shake(duration, magnitude) end)
    NgocHoi.cannonBall2Fired = false
    NgocHoi.TimeCannon2 = 13.0

end

function NgocHoi:update(dt)
    local LevelEnum = require("Game.Levels.LevelEnum")
    NgocHoi.world:update(dt)
    NgocHoi.TitleTimer = NgocHoi.TitleTimer + dt
    if (NgocHoi.TitleTimer > NgocHoi.TitleTime) then
        NgocHoi.TitleAlpha = NgocHoi.TitleAlpha - NgocHoi.FadeSpeed * dt
        if (NgocHoi.TitleAlpha < 0) then
            NgocHoi.TitleAlpha = 0
        end
        local cameraTargetY = 120
        local offsetY = cameraTargetY - NgocHoi.cameraY
        NgocHoi.cameraY = NgocHoi.cameraY + offsetY * 0.7 * dt
    end
    local rotationSpeed = 120
    -- NgocHoi.cam:lookAt(NgocHoi.cameraX, NgocHoi.cameraY)

    NgocHoi.cam:lookAt(
        NgocHoi.cameraX + NgocHoi.shakeX,
        NgocHoi.cameraY + NgocHoi.shakeY
    )

    NgocHoi.groundPositionX = NgocHoi.groundPositionX - 17 * dt
    if (NgocHoi.groundPositionX <= -NgocHoi.groundWidth) then
        NgocHoi.groundPositionX = NgocHoi.groundPositionX + NgocHoi.groundWidth
    end

    for _, cloud in ipairs(NgocHoi.clouds) do
        cloud.x = cloud.x - cloud.speed * dt
        if cloud.x < -100 then
            cloud.x = 350
        end
    end

    for i = 1, 3 do
        NgocHoi.soldier_animations[i]:update(dt)
    end

    NgocHoi.bullet_animation:update(dt)
    NgocHoi.missed_bullet_animation:update(dt)

    for i = 1, 3 do
        NgocHoi.strawTimers[i] = NgocHoi.strawTimers[i] + dt
        if NgocHoi.strawTimers[i] >= NgocHoi.strawIntervals[i] then
            NgocHoi.strawTimers[i] = NgocHoi.strawTimers[i] - NgocHoi.strawIntervals[i]
            NgocHoi.strawOffsets[i] = math.random() < 0.5 and 0 or 2
        end
    end

    if NgocHoi.shakeTime > 0 then
    NgocHoi.shakeTime = NgocHoi.shakeTime - dt
        local t = NgocHoi.shakeTime / NgocHoi.shakeDuration
        local strength = NgocHoi.shakeMagnitude * t

        NgocHoi.shakeX = love.math.random(-strength, strength)
        NgocHoi.shakeY = love.math.random(-strength, strength)
        if NgocHoi.shakeX == 0 then NgocHoi.shakeX = strength end
        if NgocHoi.shakeY == 0 then NgocHoi.shakeY = strength end
    else
        NgocHoi.shakeX = 0
        NgocHoi.shakeY = 0
    end

    NgocHoi.BulletTimer = NgocHoi.BulletTimer + dt
    if NgocHoi.BulletTimer >= NgocHoi.TimeBullet1 and NgocHoi.BulletTimer < NgocHoi.TimeBullet2 then
        if NgocHoi.Bullet1Fired == false then
            NgocHoi.Bullet1Fired = true
            NgocHoi:shake(0.08, 1)
            NgocHoi.bullet_animation:gotoFrame(1)
            NgocHoi.bullet_animation:resume()
        end
    elseif NgocHoi.BulletTimer >= NgocHoi.TimeBullet2 and NgocHoi.BulletTimer < NgocHoi.TimeBullet3 then
        if NgocHoi.Bullet2Fired == false then
            NgocHoi.Bullet2Fired = true
            NgocHoi:shake(0.08, 1)
            NgocHoi.bullet_animation:gotoFrame(1)
            NgocHoi.bullet_animation:resume()
            NgocHoi.bulletX = NgocHoi.siege_tower_positionX + 87
            NgocHoi.bulletY = NgocHoi.siege_tower_positionY + 105
        end
    elseif NgocHoi.BulletTimer >= NgocHoi.TimeBullet3 then
        if NgocHoi.Bullet3Fired == false then
            NgocHoi.Bullet3Fired = true
            NgocHoi:shake(0.08, 1)
            NgocHoi.bullet_animation:gotoFrame(1)
            NgocHoi.bullet_animation:resume()
            NgocHoi.bulletX = NgocHoi.siege_tower_positionX + 80
            NgocHoi.bulletY = NgocHoi.siege_tower_positionY + 115
        end
    end

    if NgocHoi.BulletTimer >= NgocHoi.Time_missed_bullet then
        if NgocHoi.missed_bullet_fired == false then
            NgocHoi.missed_bullet_fired = true
            NgocHoi.missed_bullet_animation:gotoFrame(1)
            NgocHoi.missed_bullet_animation:resume()
        end
    end

    if NgocHoi.BulletTimer >= NgocHoi.TimeCannon1 then
        if not NgocHoi.cannonBall1Fired then NgocHoi.cannonBall1:toss(240, 25, -10) end
        NgocHoi.cannonBall1Fired = true
    end

    if NgocHoi.BulletTimer >= NgocHoi.TimeCannon2 then
        if not NgocHoi.cannonBall2Fired then 
            NgocHoi.cannonBall2:toss(315, 35, -9)
            print("Fire cannon ball 2")
        end
        NgocHoi.cannonBall2Fired = true
    end

    NgocHoi.cannonBall1:update(dt)
    local _, y = NgocHoi.cannonBall1:getPosition()
    if (y ~= nil and y > 200) then
        NgocHoi.cannonBall1:deactivate()
        NgocHoi:shake(0.2, 3)
    end

    NgocHoi.cannonBall2:update(dt)
    
    local outOfAmmo = NgocHoi.siege_tower:update(dt)
    if outOfAmmo and not NgocHoi.zoomTime then NgocHoi.zoomTime = 0 end
    if NgocHoi.zoomTime then
        -- Zoom in on the man at the top, who drops a cannon ball down to the floor below
        NgocHoi.zoomTime = NgocHoi.zoomTime + dt
        local t = math.min(1, NgocHoi.zoomTime / 1.5)
        t = t * t * (3 - 2 * t)
        NgocHoi.cam:zoomTo(1 + 2 * t)
        NgocHoi.cam:lookAt(NgocHoi.cameraX + 28 * t, NgocHoi.cameraY - 22 * t)
        if NgocHoi.zoomTime >= 2.4 then
            return LevelEnum.SoldierDropBall
        end
    end
    return LevelEnum.Nothing

    -- print("Bullet Timer: " .. NgocHoi.BulletTimer)
end

function NgocHoi:draw(windowWidth, windowHeight)
    love.graphics.push()
    love.graphics.clear(1, 1, 1, 1)

    local scale, fontScale, offsetX, offsetY, offsetXCameraMode, offsetYCameraMode = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
    love.graphics.translate(offsetXCameraMode, offsetYCameraMode)
    love.graphics.scale(scale, scale)

    NgocHoi.cam:attach()
        love.graphics.draw(NgocHoi.skyMesh)
        
        for _, cloud in ipairs(NgocHoi.clouds) do
            love.graphics.draw(NgocHoi.cloudImage, cloud.x, cloud.y)
        end

        NgocHoi.world:draw()

        love.graphics.draw(NgocHoi.ground, NgocHoi.groundPositionX, NgocHoi.groundPositionY)
        love.graphics.draw(NgocHoi.ground, NgocHoi.groundPositionX + NgocHoi.groundWidth, 200)
        love.graphics.draw(NgocHoi.ground, NgocHoi.groundPositionX - NgocHoi.groundWidth, 200)

        NgocHoi.siege_tower:draw(scale, fontScale, offsetX, offsetY)
        

        NgocHoi.soldier_animations[1]:draw(NgocHoi.soldier_spritesheet, 70, 183)
        NgocHoi.soldier_animations[2]:draw(NgocHoi.soldier_spritesheet, 35, 185)
        NgocHoi.soldier_animations[3]:draw(NgocHoi.soldier_spritesheet, 0, 181)


        love.graphics.draw(NgocHoi.straw_straight, 65, 178 + NgocHoi.strawOffsets[1])
        love.graphics.draw(NgocHoi.straw_straight, 32, 179 + NgocHoi.strawOffsets[2])
        love.graphics.draw(NgocHoi.straw_straight, -2, 176 + NgocHoi.strawOffsets[3])

        if NgocHoi.bullet_animation.status ~= "paused" then
            NgocHoi.bullet_animation:draw(NgocHoi.bullet_spritesheet, NgocHoi.bulletX, NgocHoi.bulletY)
        end

        if NgocHoi.missed_bullet_animation.status ~= "paused" then
            NgocHoi.missed_bullet_animation:draw(NgocHoi.missed_bullet_spritesheet, NgocHoi.missed_bulletX, NgocHoi.missed_bulletY)
        end

        
        NgocHoi.cannonBall1:draw()
        NgocHoi.cannonBall2:draw()

        if NgocHoi.zoomTime and NgocHoi.zoomTime > 1.4 then
            local fallen = NgocHoi.zoomTime - 1.4
            love.graphics.setColor(0, 0, 0, 1)
            love.graphics.circle("fill", 143, 96 + 40 * fallen * fallen, 3)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.points(142, 95 + 40 * fallen * fallen)
        end

    NgocHoi.cam:detach()
    love.graphics.pop()

    
 
    love.graphics.push()
    local fontLoader = FontLoader:getInstance()
    local defaultFont = love.graphics.getFont()
    local font = fontLoader:loadFont("Texturina", math.floor(scale * 20))
    love.graphics.origin()
    love.graphics.setColor(0, 0, 0, NgocHoi.TitleAlpha)
    love.graphics.setFont(font)
    love.graphics.print("Ngọc Hồi, 1789", math.floor(offsetX + 10 * scale), math.floor(offsetY + 10 * scale))
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(defaultFont)
    love.graphics.pop()
end

function NgocHoi:unload()
    
end

return NgocHoi