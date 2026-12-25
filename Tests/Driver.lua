-- Drives the real game from code: jumps to a level, presses keys and moves time forward.
-- Used by the play, shot and test commands (see Tests/README.md).
local Driver = {}

local GameManager = require("Game.GameManager")
local InputManager = require("Game.Input.InputManager")
local LevelEnum = require("Game.Levels.LevelEnum")
local LevelLoader = require("Game.Levels.LevelLoader")
local TransitionManager = require("Game.Transitions.TransitionManager")
local Progress = require("Game.Progress")

local STEP = 1 / 60
local DRAW_EVERY = 15 -- steps between draws, so tests also catch drawing errors

-- Level name -> module path, taken from the game's own LevelLoader
Driver.levelModules = {}
for name, level in pairs(LevelEnum) do
    Driver.levelModules[name] = LevelLoader.modules[level]
end

local realIsDown = love.keyboard.isDown
local held = {}
local steps = 0

-- Replace the keyboard (and hardware controls) with keys pressed from code
function Driver.takeControls()
    -- Never write over the player's saved progress
    Progress.file = "progress-test.txt"
    Progress.reset()
    love.keyboard.isDown = function(...)
        for _, key in ipairs({...}) do
            if held[key] then return true end
        end
        return false
    end
    Driver.realPeripherals = Driver.realPeripherals or InputManager.HandlePeripherals
    Driver.realLeftTrigger = Driver.realLeftTrigger or InputManager.getLeftTriggerValue
    Driver.realRightTrigger = Driver.realRightTrigger or InputManager.getRightTriggerValue
    InputManager.HandlePeripherals = function() end
    InputManager.getLeftTriggerValue = function() return 0 end
    InputManager.getRightTriggerValue = function() return 0 end
end

-- Give the controls back to the player
function Driver.releaseControls()
    held = {}
    love.keyboard.isDown = realIsDown
    InputManager.HandlePeripherals = Driver.realPeripherals
    InputManager.getLeftTriggerValue = Driver.realLeftTrigger
    InputManager.getRightTriggerValue = Driver.realRightTrigger
end

function Driver.draw()
    love.graphics.origin()
    love.graphics.clear(love.graphics.getBackgroundColor())
    love.draw()
    love.graphics.present()
end

function Driver.step()
    GameManager:update(STEP)
    steps = steps + 1
    if steps % DRAW_EVERY == 0 then Driver.draw() end
end

function Driver.wait(seconds)
    for _ = 1, math.ceil(seconds / STEP) do Driver.step() end
end

-- Move time forward until condition() is true. Errors after `timeout` game seconds.
function Driver.waitUntil(description, timeout, condition)
    for _ = 1, math.ceil(timeout / STEP) do
        if condition() then return end
        Driver.step()
    end
    if not condition() then
        error("waited " .. timeout .. "s of game time for: " .. description, 2)
    end
end

function Driver.hold(key) held[key] = true end
function Driver.release(key) held[key] = nil end

function Driver.tap(key)
    Driver.hold(key)
    Driver.wait(0.05)
    Driver.release(key)
    Driver.wait(0.05)
end

-- Hold a key until condition() is true, then let go
function Driver.holdUntil(key, description, timeout, condition)
    Driver.hold(key)
    Driver.waitUntil(description, timeout, condition)
    Driver.release(key)
end

-- Press a focused hold-to-confirm button
function Driver.confirm()
    Driver.hold("j")
    Driver.wait(1.1)
    Driver.release("j")
end

function Driver.level(name)
    return require(Driver.levelModules[name])
end

function Driver.levelName()
    for name, path in pairs(Driver.levelModules) do
        if package.loaded[path] == GameManager.currentLevel then return name end
    end
    return "unknown"
end

-- True once transitions and the loading screen are over
function Driver.isReady()
    local loadScreen = rawget(GameManager.currentLevel, "loadScreen")
    return not TransitionManager.isTransitioning and (loadScreen == nil or loadScreen:isDone())
end

function Driver.waitForLevel(name, timeout)
    Driver.waitUntil("level " .. name, timeout or 5, function() return Driver.levelName() == name end)
    Driver.waitUntil(name .. " to finish loading", 15, Driver.isReady)
end

-- Load a level from scratch, skipping its loading screen. `fromStart` hands it over as it begins, otherwise
-- Ball Drop's drop-in is let go by too.
function Driver.openLevel(name, fromStart)
    held = {}
    TransitionManager.isTransitioning = false
    TransitionManager.state = "none"
    GameManager.pauseScreen = require("Game.Pause").new(love.graphics.getDimensions())
    GameManager.currentLevelEnum = LevelEnum[name]
    GameManager.currentLevel = LevelLoader:loadLevel(LevelEnum[name])
    Driver.waitForLevel(name)
    if fromStart then return end
    Driver.waitUntil(name .. " to begin", 3, function() return not rawget(GameManager.currentLevel, "dropping") end)
    Driver.wait(0.1) -- let the level see that no keys are held
end

return Driver
