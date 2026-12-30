local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")
local DrawText = require("Game.Custom.DrawText")
local InputManager = require("Game.Input.InputManager")

local OVERLAY_ALPHA = 0.5
local Pause = {}
Pause.__index = Pause

function Pause.new(windowWidth, windowHeight)
    local self = setmetatable({}, Pause)
    self.isPaused = false
    self.panelY = -200
    self.targetPanelY = (BASE_H - 200) / 2
    self.panelX = (BASE_W - 300) / 2
    self.panelWidth = 300
    self.panelHeight = 200
    self.windowWidth = windowWidth
    self.windowHeight = windowHeight
    self.options = {"Resume", "Restart level", "Main menu", "Quit game"}
    self.selected = 1
    self.animating = false
    self.animationTime = 0
    self.animationDuration = 0.5
    self.animationCurrentDuration = 0.5
    self.overlayAlpha = 0
    self.fadingIn = false
    return self
end

function Pause:draw(windowWidth, windowHeight)
    love.graphics.push()
    local scale, fontScale, offsetX, offsetY, offsetXCameraMode, offsetYCameraMode = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale, scale)

    -- Overlay
    love.graphics.setColor(0, 0, 0, self.overlayAlpha)
    love.graphics.rectangle("fill", 0, 0, BASE_W, BASE_H)
    -- Panel
    love.graphics.setColor(0.2, 0.2, 0.2, 1)
    love.graphics.rectangle("fill", self.panelX, self.panelY, self.panelWidth, self.panelHeight, 0, 0)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.pop()

    local centerX = self.panelX + self.panelWidth / 2
    DrawText.print("Paused", centerX, self.panelY + 20, scale, offsetX, offsetY, {
        fontSize = 20, align = "center",
        color = {r = 1, g = 1, b = 1, a = 1},
    })

    for i, option in ipairs(self.options) do
        local color = (i == self.selected) and {r = 1, g = 1, b = 0, a = 1} or {r = 1, g = 1, b = 1, a = 1}
        DrawText.print(option, centerX, self.panelY + 56 + (i - 1) * 32, scale, offsetX, offsetY, {
            fontSize = 16, align = "center",
            color = color,
        })
    end
end

function Pause:toggle()
    self.isPaused = not self.isPaused
    if (self.isPaused) then
        self.selected = 1
        self:movePanelDown()
    else self:movePanelUp() end
end

local function easeOutCubic(t)
    return 1 - (1 - t)^3
end

function Pause:movePanelDown()
    self.animating = true
    self.animationTime = 0
    self.animationCurrentDuration = self.animationDuration
    self.fadingIn = true
    self.panelY = -self.panelHeight
end

function Pause:movePanelUp()
    self.animating = true
    self.animationTime = 0
    self.animationCurrentDuration = self.animationDuration * 0.4
    self.fadingIn = false
    self.panelStartY = self.panelY
end

-- F, J or pushing the knob picks an option
function Pause:choose()
    local option = self.options[self.selected]
    local GameManager = require("Game.GameManager")
    local LevelEnum = require("Game.Levels.LevelEnum")
    self:toggle()
    if option == "Restart level" and GameManager.currentLevelEnum then
        -- A level with modes keeps the one being played: to change it, leave to the level list
        local level = GameManager.currentLevel
        if level.modes and not level.choosing then level.keepMode = true end
        GameManager:loadLevel(GameManager.currentLevelEnum)
    elseif option == "Main menu" then
        GameManager:loadLevel(LevelEnum.StartMenu)
    elseif option == "Quit game" then
        love.event.quit()
    end
end

function Pause:update(dt)
    if self.isPaused then
        if InputManager:isEventUpKeyPressed() or InputManager:isEventKY040LeftTurned() then
            self.selected = ((self.selected - 2) % #self.options) + 1
        elseif InputManager:isEventDownKeyPressed() or InputManager:isEventKY040RightTurned() then
            self.selected = (self.selected % #self.options) + 1
        elseif InputManager:isEventConfirmPressed() then
            self:choose()
        end
    end

    if self.animating then
        self.animationTime = self.animationTime + dt
        local t = math.min(self.animationTime / self.animationCurrentDuration, 1)
        if self.fadingIn then
            local ease = easeOutCubic(t)
            self.panelY = -self.panelHeight + (self.targetPanelY + self.panelHeight) * ease
            self.overlayAlpha = OVERLAY_ALPHA * ease
        else
            self.panelY = self.panelStartY + (-self.panelHeight - self.panelStartY) * t
            self.overlayAlpha = OVERLAY_ALPHA * (1 - t)
        end
        if t >= 1 then
            self.panelY = self.fadingIn and self.targetPanelY or -self.panelHeight
            self.overlayAlpha = self.fadingIn and OVERLAY_ALPHA or 0
            self.animating = false
        end
    end
end

return Pause
