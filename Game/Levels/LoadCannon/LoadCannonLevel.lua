local Level = require("Game.Levels.Level")
local LoadCannonLevel = setmetatable({}, {__index = Level})
LoadCannonLevel.__index = LoadCannonLevel

local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")
local InputManager = require("Game.Input.InputManager")

local bf = require("Game/Libraries/breezefield-master")
local DEBUG = false

function LoadCannonLevel:load()
    LoadCannonLevel.worldGravity = 250
    LoadCannonLevel.world = bf.newWorld(0, LoadCannonLevel.worldGravity, true)

    LoadCannonLevel.cameraX = 120
    LoadCannonLevel.cameraY = 120

    local camera = require("Game.Libraries.camera")
    LoadCannonLevel.cam = camera()
    LoadCannonLevel.cam:lookAt(LoadCannonLevel.cameraX, LoadCannonLevel.cameraY)
    
    LoadCannonLevel.shakeTime = 0
    LoadCannonLevel.shakeDuration = 0
    LoadCannonLevel.shakeMagnitude = 0
    LoadCannonLevel.shakeX = 0
    LoadCannonLevel.shakeY = 0

    LoadCannonLevel.roomSprite = love.graphics.newImage("Resources/Images/levels/LoadCannon/LowerSiegeTower.png")
    LoadCannonLevel.roomSprite:setFilter("nearest", "nearest")

    LoadCannonLevel.cannonSprite = love.graphics.newImage("Resources/Images/levels/LoadCannon/LowerCannon.png")
    LoadCannonLevel.cannonSprite:setFilter("nearest", "nearest")

    local LostScreenUI = require("Game.UI.LostScreenUI")
    local LevelEnum = require("Game.Levels.LevelEnum")
    LoadCannonLevel.isLost = false
    LoadCannonLevel.lostScreen = LostScreenUI.new(function()
        local GameManager = require("Game.GameManager")
        GameManager:loadLevel(LevelEnum.SoldierLoadCannon)
    end)

    local function onLostAnimationComplete()
        LoadCannonLevel.isLost = true
        LoadCannonLevel.lostScreen:trigger("You Lost!", "Retry")
    end

    LoadCannonLevel.soldier = require("Game.Levels.LoadCannon.LoadRoleSoldier")
    LoadCannonLevel.soldier:load(
        function() LoadCannonLevel.spawnCannonBall() end,
        function() return LoadCannonLevel.isCannonBallInStraw() end,
        function(visible) LoadCannonLevel.setCannonBallVisible(visible) end,
        function(dur, mag) LoadCannonLevel:shake(dur, mag) end,
        onLostAnimationComplete
    )

    LoadCannonLevel.strawDampingImage = love.graphics.newImage("Resources/Images/levels/LoadCannon/StrawDamping.png")
    LoadCannonLevel.strawDampingImage:setFilter("nearest", "nearest")

    LoadCannonLevel.cannonBallImage = love.graphics.newImage("Resources/Images/levels/LoadCannon/CannonBall.png")
    LoadCannonLevel.cannonBallImage:setFilter("nearest", "nearest")

    LoadCannonLevel.isBallSpawned = false
    LoadCannonLevel.hasHitStraw = false

    LoadCannonLevel.strawDampingCollider = LoadCannonLevel.world:newCollider("Rectangle", {95, 152, 30, 6})
    LoadCannonLevel.strawDampingCollider:setType("static")

    LoadCannonLevel.headColliderPosition = { X = 120, Y = 128}
    LoadCannonLevel.headCollider = LoadCannonLevel.world:newCollider("Circle",
        {LoadCannonLevel.headColliderPosition.X, LoadCannonLevel.headColliderPosition.Y, 4}
    )
    LoadCannonLevel.headCollider:setType("kinematic")
    LoadCannonLevel.headCollider:setFixedRotation(true)

    -- Breezefield callback
    LoadCannonLevel.strawDampingCollider.enter = function(self, other, contact)
        if other == LoadCannonLevel.cannonBallCollider and not LoadCannonLevel.hasHitStraw then
            LoadCannonLevel.hasHitStraw = true
            LoadCannonLevel:shake(0.1, 1) -- Very light thump
        end
    end

    LoadCannonLevel.headCollider.enter = function(self, other, contact)
        if other == LoadCannonLevel.cannonBallCollider then
            local fallingState = 7 -- SoldierStateEnum.Falling is 7 internally
            
            -- Only trigger if the soldier isn't already falling
            if LoadCannonLevel.soldier.state ~= fallingState then
                LoadCannonLevel.soldier.state = fallingState
                LoadCannonLevel.soldier.fallingAnimation:gotoFrame(1)
            end
        end
    end

    LoadCannonLevel.backCannonBallsSprite = love.graphics.newImage("Resources/Images/levels/LoadCannon/BackCannonBalls.png")
    LoadCannonLevel.backCannonBallsSprite:setFilter("nearest", "nearest")

    LoadCannonLevel.previousCrankVal = InputManager:getCrankValue()

    -- The stars from Ball Drop go into the cannon with the powder charge
    LoadCannonLevel.stars = require("Game.Progress").stars
    LoadCannonLevel.starImage = love.graphics.newImage("Resources/Images/shared/effects/lone_star.png")
    LoadCannonLevel.starImage:setFilter("nearest", "nearest")
    LoadCannonLevel.starFlight = nil -- seconds since the charge went in

end

function LoadCannonLevel:shake(duration, magnitude)
    LoadCannonLevel.shakeDuration = duration
    LoadCannonLevel.shakeTime = duration
    LoadCannonLevel.shakeMagnitude = magnitude
end

function LoadCannonLevel:spawnCannonBall()
    if LoadCannonLevel.isBallSpawned then
        return
    end
    print("Spawning cannon ball")
    LoadCannonLevel.isBallSpawned = true
    LoadCannonLevel.hasHitStraw = false
    local radius = 4
    LoadCannonLevel.cannonBallCollider = LoadCannonLevel.world:newCollider("Circle", {95, 0, radius})
    LoadCannonLevel.cannonBallCollider:setType("dynamic")
    LoadCannonLevel.cannonBallCollider:setRestitution(0.3)
    LoadCannonLevel.cannonBallVisible = true
end

function LoadCannonLevel:isCannonBallInStraw()
    if not LoadCannonLevel.isBallSpawned then
        return false
    end
    local _, ballY = LoadCannonLevel.cannonBallCollider:getPosition()
    local _, ballSpeedY = LoadCannonLevel.cannonBallCollider:getLinearVelocity()
    local result =  ballY > 144 and ballY < 145 and ballSpeedY >= 0 and ballSpeedY < 1
    if DEBUG then
        print("Ball is in straw: " .. tostring(result) .. ", Ball Y: " .. ballY .. ", Ball Speed Y: " .. ballSpeedY)
    end
    return result
end

function LoadCannonLevel.setCannonBallVisible(visible)
    LoadCannonLevel.cannonBallVisible = visible
    print("Setting cannon ball visible: " .. tostring(visible))
end

function LoadCannonLevel:update(dt)
    local LevelEnum = require("Game.Levels.LevelEnum")
    local res = LoadCannonLevel.soldier:update(dt)

    -- State 3, walking left, begins when the charge is in
    if LoadCannonLevel.soldier.state == 3 and not LoadCannonLevel.starFlight and LoadCannonLevel.stars > 0 then
        LoadCannonLevel.starFlight = 0
        require("Game.Audio.Sfx").play("star")
    end
    if LoadCannonLevel.starFlight then
        LoadCannonLevel.starFlight = LoadCannonLevel.starFlight + dt
    end
    LoadCannonLevel.world:update(dt)
    
    if LoadCannonLevel.isLost and LoadCannonLevel.lostScreen then
        LoadCannonLevel.lostScreen:update(dt)
    end
    if LoadCannonLevel.isBallSpawned then
        if DEBUG then
            local _, ballY = LoadCannonLevel.cannonBallCollider:getPosition()
            print("Ball Y position: " .. ballY)
        end
    end

    if (LoadCannonLevel.soldier.crankValue <= -13.9 and LoadCannonLevel.soldier.crankValue >= -15.75) then
        print("Moving head collider")
        LoadCannonLevel.headColliderPosition.X = LoadCannonLevel.headColliderPosition.X + InputManager:getCrankValue() * LoadCannonLevel.soldier.carrySpeed * dt
        LoadCannonLevel.headCollider:setPosition(
            LoadCannonLevel.headColliderPosition.X, LoadCannonLevel.headColliderPosition.Y
        )
    end

    
    if LoadCannonLevel.shakeTime and LoadCannonLevel.shakeTime > 0 then
        LoadCannonLevel.shakeTime = LoadCannonLevel.shakeTime - dt
        local t = LoadCannonLevel.shakeTime / LoadCannonLevel.shakeDuration
        local strength = LoadCannonLevel.shakeMagnitude * t
        LoadCannonLevel.shakeX = love.math.random(-strength, strength)
        LoadCannonLevel.shakeY = love.math.random(-strength, strength)
        if LoadCannonLevel.shakeX == 0 then LoadCannonLevel.shakeX = strength end
        if LoadCannonLevel.shakeY == 0 then LoadCannonLevel.shakeY = strength end
    else
        LoadCannonLevel.shakeX = 0
        LoadCannonLevel.shakeY = 0
    end

    LoadCannonLevel.cam:lookAt(
        LoadCannonLevel.cameraX + LoadCannonLevel.shakeX,
        LoadCannonLevel.cameraY + LoadCannonLevel.shakeY
    )
    
    if not res then
        return LevelEnum.Nothing
    else
        return LevelEnum.TowerBlastFort
    end
end

function LoadCannonLevel:draw(windowWidth, windowHeight)
    local scale, fontScale, offsetX, offsetY, offsetXCameraMode, offsetYCameraMode = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
    love.graphics.push()
    love.graphics.translate(offsetXCameraMode, offsetYCameraMode)
    love.graphics.scale(scale, scale)

    LoadCannonLevel.cam:attach()
        
        love.graphics.draw(self.roomSprite, 0, 0)
        LoadCannonLevel.soldier:draw()
        if self.isBallSpawned and LoadCannonLevel.cannonBallVisible then
            local ballX, ballY = LoadCannonLevel.cannonBallCollider:getPosition()
            love.graphics.draw(LoadCannonLevel.cannonBallImage, ballX, ballY, 0, 1, 1, LoadCannonLevel.cannonBallImage:getWidth() / 2, LoadCannonLevel.cannonBallImage:getHeight() / 2)
        end
        if LoadCannonLevel.cannonBallVisible then
            love.graphics.draw(self.backCannonBallsSprite, 0, 0)
            love.graphics.draw(LoadCannonLevel.soldier.topCannonBallSprite, 3, 11)
        end
        love.graphics.draw(self.cannonSprite, 0, 0)
        love.graphics.draw(LoadCannonLevel.strawDampingImage, 2, -1)
        love.graphics.draw(LoadCannonLevel.strawDampingImage, 0, 0)
        
        LoadCannonLevel:drawStars()

        if LoadCannonLevel.isLost then
            -- Dark overlay (blur simulation)
            love.graphics.setColor(0, 0, 0, 0.7)
            love.graphics.rectangle("fill", -1000, -1000, 2000, 2000)
            love.graphics.setColor(1, 1, 1, 1)
        end
        
    LoadCannonLevel.cam:detach()
    love.graphics.pop()
    
    if LoadCannonLevel.isLost and LoadCannonLevel.lostScreen then
        love.graphics.push()
        love.graphics.translate(offsetX, offsetY)
        love.graphics.scale(scale, scale)
        LoadCannonLevel.lostScreen:draw(scale, fontScale, offsetX, offsetY)
        love.graphics.pop()
    end
end

-- The stars leave the bar at the top left one after another and drop into the muzzle
function LoadCannonLevel:drawStars()
    local FROM_X, FROM_Y, TO_X, TO_Y = 10, 10, 192, 116
    local flight = LoadCannonLevel.starFlight
    love.graphics.setColor(1, 1, 1, 1)
    for i = 1, LoadCannonLevel.stars do
        local t = flight and math.max(0, math.min(1, (flight - (i - 1) * 0.15) / 0.7)) or 0
        if t < 1 then
            local x = FROM_X + (i - 1) * 12
            local ease = t * t * (3 - 2 * t)
            love.graphics.draw(LoadCannonLevel.starImage, x + (TO_X - x) * ease,
                FROM_Y + (TO_Y - FROM_Y) * ease - math.sin(t * math.pi) * 40, 0, 0.6, 0.6)
        end
    end
    if flight and flight > 0.7 and flight < 2.6 then
        love.graphics.setColor(1, 200/255, 51/255, 1)
        love.graphics.print("+ explosive power", 110, 80 - (flight - 0.7) * 8, 0, 0.75, 0.75)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function LoadCannonLevel:unload()
end

return LoadCannonLevel