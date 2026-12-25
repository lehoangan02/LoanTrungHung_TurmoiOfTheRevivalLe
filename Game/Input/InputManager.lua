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
local wasJKeyPressed = false
local jSignaled = false



local KY040 = require("Game.Input.KY040")
local Controller = require("Game.Input.Controller")
local AS5600 = require("Game.Input.AS5600")
local controller = Controller:new()
local rudderButtonMultiplier = 0.8
local handCrankMultiplier = 3
local joystickMultiplier = 10
local triggerMultiplier = 1.3

local currentCrankValue = 0
local knobHeld = false

-- The KY-040 knob clicks 20 times per turn
local knobClickAngle = 2 * math.pi / 20
-- How fast holding J or K, or a trigger, turns the crank, in radians per second
local heldTurnSpeed = math.pi

-- Radians the crank turned since the last frame, clockwise positive. It counts every knob click and
-- gives the same turn at any frame rate, so new code should use this instead of getCrankValue.
InputManager.crankTurn = 0
-- The part of this frame's turn that came from the AS5600
InputManager.sensorTurn = 0


function InputManager:load(pauseCallback)
    InputManager.pauseCallback = pauseCallback
end

function InputManager:update(dt)
    InputManager:HandleEvents()
    InputManager:HandlePeripherals()
    InputManager:CaluclateCrankValue(dt)
    InputManager:CalculateCrankTurn(dt)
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

-- F, J or a push of the knob, once per press
function InputManager:isEventConfirmPressed()
    return fSignaled or jSignaled or InputManager:isEventKY040ButtonPressed()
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

-- True from the knob being pushed until it is let go
function InputManager:isKnobButtonHeld()
    return knobHeld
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
    local isJCurrentlyPressed = love.keyboard.isDown("j")
    jSignaled = isJCurrentlyPressed and not wasJKeyPressed
    wasJKeyPressed = isJCurrentlyPressed
end

function InputManager:HandlePeripherals()
    InputManager.sensorTurn = AS5600:takeTurn()
    KY040:update()
    if KY040:isEventPressed("ENCODER_BUTTON") then knobHeld = true end
    if KY040:isEventPressed("ENCODER_BUTTON_UP") then knobHeld = false end
    controller:update()
end

function InputManager:HandlePause()
    if InputManager:isEventPauseKeyPressed() then
        print("Pause key pressed. Toggling pause state.")
        InputManager.pauseCallback()
    end
end

function InputManager:CaluclateCrankValue(dt)
    -- Levels that still use the crank value get the sensor at the same size as one knob click per 18 degrees
    currentCrankValue = InputManager.sensorTurn / knobClickAngle * handCrankMultiplier / 60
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

function InputManager:CalculateCrankTurn(dt)
    local held = InputManager:getLeftTriggerValue() - InputManager:getRightTriggerValue()
    if InputManager:isRightRudderPressed() then
        held = held + 1
    elseif InputManager:isLeftRudderPressed() then
        held = held - 1
    end

    InputManager.crankTurn = held * heldTurnSpeed * dt
        + InputManager:getKnobClicks() * knobClickAngle
        + InputManager:getLeftStickRotation() + InputManager:getRightStickRotation()
        + InputManager.sensorTurn
end

return InputManager