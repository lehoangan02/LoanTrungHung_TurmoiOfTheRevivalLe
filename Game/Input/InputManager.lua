local InputManager = {}

local wasPauseKeyPressed = false
local pauseSignaled = false
local wasFKeyPressed = false
local fSignaled = false
local wasUpKeyPressed = false
local upSignaled = false
local wasDownKeyPressed = false
local downSignaled = false
local wasLeftKeyPressed = false
local leftSignaled = false
local wasRightKeyPressed = false
local rightSignaled = false



local KY040 = require("Game.Input.KY040")
local Controller = require("Game.Input.Controller")
local controller = Controller:new()
local rudderButtonMultiplier = 0.8
local handCrankMultiplier = 3
local joystickMultiplier = 10
local triggerMultiplier = 1.3

local currentCrankValue = 0


function InputManager:load(pauseCallback)
    InputManager.pauseCallback = pauseCallback
end

function InputManager:update(dt)
    InputManager:HandleEvents()
    InputManager:HandlePeripherals()
    InputManager:CaluclateCrankValue(dt)
    InputManager:HandlePause()
end

function InputManager:isEventFKeyPressed()
    return fSignaled
end

function InputManager:isEventPauseKeyPressed()
    return pauseSignaled
end

function InputManager:isEventUpKeyPressed()
    return upSignaled
end

function InputManager:isEventDownKeyPressed()
    return downSignaled
end

function InputManager:isEventLeftKeyPressed()
    return leftSignaled
end

function InputManager:isEventRightKeyPressed()
    return rightSignaled
end

function InputManager:isKeyRightPressed()
    return love.keyboard.isDown("right") or love.keyboard.isDown("d")
end

function InputManager:isKeyLeftPressed()
    return love.keyboard.isDown("left") or love.keyboard.isDown("a")
end

function InputManager:isKeyUpPressed()
    return love.keyboard.isDown("up") or love.keyboard.isDown("w")
end

function InputManager:isKeyDownPressed()
    return love.keyboard.isDown("down") or love.keyboard.isDown("s")
end

function InputManager:isLeftRudderPressed()
    return love.keyboard.isDown("j")
end
    
function InputManager:isRightRudderPressed()
    return love.keyboard.isDown("k")
end

function InputManager:isEventKY040ButtonPressed()
    return KY040:isEventPressed("ENCODER_BUTTON")
end

function InputManager:isEventKY040RightTurned()
    return KY040:isEventPressed("ENCODER_RIGHT")
end

function InputManager:isEventKY040LeftTurned()
    return KY040:isEventPressed("ENCODER_LEFT")
end

-- Knob clicks this frame: right is positive, left is negative
function InputManager:getKnobClicks()
    return KY040:getCount("ENCODER_RIGHT") - KY040:getCount("ENCODER_LEFT")
end

function InputManager:getLeftStickRotation()
    return controller:leftStickRotation()
end

function InputManager:getRightStickRotation()
    return controller:rightStickRotation()
end

function InputManager:getLeftTriggerValue()
    return controller:leftTriggerValue()
end

function InputManager:getRightTriggerValue()
    return controller:rightTriggerValue()
end

function InputManager:getRudderMultiplier()
    return rudderButtonMultiplier
end

function InputManager:getHandCrankMultiplier()
    return handCrankMultiplier
end

function InputManager:getJoystickMultiplier()
    return joystickMultiplier
end

function InputManager:getTriggerMultiplier()
    return triggerMultiplier
end

function InputManager:getCrankValue()
    -- print("Current Crank Value: ", currentCrankValue)
    return currentCrankValue
end

function InputManager:HandleEvents()
    local isCurrentlyPressed = love.keyboard.isDown("p")
    pauseSignaled = isCurrentlyPressed and not wasPauseKeyPressed
    wasPauseKeyPressed = isCurrentlyPressed
    local isFCurrentlyPressed = love.keyboard.isDown("f")
    fSignaled = isFCurrentlyPressed and not wasFKeyPressed
    wasFKeyPressed = isFCurrentlyPressed
    local isUpCurrentlyPressed = love.keyboard.isDown("up") or love.keyboard.isDown("w")
    upSignaled = isUpCurrentlyPressed and not wasUpKeyPressed
    wasUpKeyPressed = isUpCurrentlyPressed
    local isDownCurrentlyPressed = love.keyboard.isDown("down") or love.keyboard.isDown("s")
    downSignaled = isDownCurrentlyPressed and not wasDownKeyPressed
    wasDownKeyPressed = isDownCurrentlyPressed
    local isLeftCurrentlyPressed = love.keyboard.isDown("left") or love.keyboard.isDown("a")
    leftSignaled = isLeftCurrentlyPressed and not wasLeftKeyPressed
    wasLeftKeyPressed = isLeftCurrentlyPressed
    local isRightCurrentlyPressed = love.keyboard.isDown("right") or love.keyboard.isDown("d")
    rightSignaled = isRightCurrentlyPressed and not wasRightKeyPressed
    wasRightKeyPressed = isRightCurrentlyPressed
end

function InputManager:HandlePeripherals()
    KY040:update()
    controller:update()
end

function InputManager:HandlePause()
    if InputManager:isEventPauseKeyPressed() then
        print("Pause key pressed. Toggling pause state.")
        InputManager.pauseCallback()
    end
end

function InputManager:CaluclateCrankValue(dt)
    currentCrankValue = 0
    if InputManager:isRightRudderPressed() then
        currentCrankValue = currentCrankValue + dt * InputManager:getRudderMultiplier()
    elseif InputManager:isLeftRudderPressed() then
        currentCrankValue = currentCrankValue - dt * InputManager:getRudderMultiplier()
    end

    if InputManager:isEventKY040RightTurned() then
        currentCrankValue = currentCrankValue + dt * InputManager:getHandCrankMultiplier()
    elseif InputManager:isEventKY040LeftTurned() then
        currentCrankValue = currentCrankValue - dt * InputManager:getHandCrankMultiplier()
    end

    local stickRot = InputManager:getLeftStickRotation() + InputManager:getRightStickRotation()
    currentCrankValue = currentCrankValue + stickRot * dt * InputManager:getJoystickMultiplier()

    local triggerVal = InputManager:getLeftTriggerValue() - InputManager:getRightTriggerValue()
    currentCrankValue = currentCrankValue + triggerVal * dt * InputManager:getTriggerMultiplier()
end

return InputManager