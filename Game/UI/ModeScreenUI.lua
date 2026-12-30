-- The screen before a level that has modes (see Game/Levels/Modes.lua): Easy, Medium or Hard, each with its men,
-- hearts and armor, and a way back to the level list. Its controls are the level list's: the arrows or a click of the knob
-- choose, and holding the crank (J) confirms. It draws in 240x240 coordinates.
local Kit = require("Game.Levels.Kit")
local Modes = require("Game.Levels.Modes")
local InputManager = require("Game.Input.InputManager")
local HoldTextButton = require("Game.UI.Button.HoldTextButton")

local ModeScreenUI = {}
ModeScreenUI.__index = ModeScreenUI

local ROW = { x = 10, y = 42, width = 220, height = 46, gap = 5 }
local BACK = { x = 60, y = 197, width = 120, height = 20 }

-- level: its title, `modes`, `mode` (the one to start on) and menCount(key). onPick(key), with nil for the level list.
function ModeScreenUI.new(level, onPick)
    local self = setmetatable({ level = level, rows = {} }, ModeScreenUI)
    local function add(key, box)
        local row = HoldTextButton:new(box.x, box.y, box.width, box.height, function() onPick(key) end)
        row.key = key
        table.insert(self.rows, row)
    end
    for i, mode in ipairs(Modes.list) do
        add(mode.key, { x = ROW.x, y = ROW.y + (i - 1) * (ROW.height + ROW.gap), width = ROW.width,
            height = ROW.height })
    end
    add(nil, BACK)
    self.selected = Modes.index(level.mode)
    self.rows[self.selected]:setFocus(true)
    return self
end

function ModeScreenUI:move(by)
    local to = math.max(1, math.min(#self.rows, self.selected + by))
    if to == self.selected then return end
    self.rows[self.selected]:setFocus(false)
    self.rows[self.selected].progress = 0
    self.selected = to
    self.rows[to]:setFocus(true)
end

function ModeScreenUI:update(dt)
    if InputManager:isEventUpKeyPressed() or InputManager:isEventLeftKeyPressed()
        or InputManager:isEventKY040LeftTurned() then
        self:move(-1)
    elseif InputManager:isEventDownKeyPressed() or InputManager:isEventRightKeyPressed()
        or InputManager:isEventKY040RightTurned() then
        self:move(1)
    end
    for _, row in ipairs(self.rows) do row:update(dt) end
end

-- One of the Mạc, small
local function man(x, y)
    Kit.set(0x000000)
    love.graphics.circle("fill", x, y - 4, 4, 12)
    love.graphics.rectangle("fill", x - 5, y, 10, 8, 2, 2)
    Kit.set(0xd3b988)
    love.graphics.circle("fill", x, y - 4, 2.5, 12)
    Kit.set(0x3d5c4a)
    love.graphics.rectangle("fill", x - 3.5, y + 1.5, 7, 5)
end

local function number(value, x, y)
    Kit.text(tostring(value), x, y, { size = 14, width = 40, align = "left" })
end

local function frame(row, selected)
    local x, y, w, h = row.x, row.y, row.width, row.height
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 2, y - 2, w + 4, h + 4, 6, 6)
    if selected then
        Kit.set(0xffc833)
        love.graphics.rectangle("fill", x - 1, y - 1, w + 2, h + 2, 5, 5)
    end
    Kit.set(selected and 0xfdf6e3 or 0xd9d4c6)
    love.graphics.rectangle("fill", x + 2, y + 2, w - 4, h - 4, 4, 4)
    if row.progress > 0 then
        Kit.set(0xffc833)
        love.graphics.rectangle("fill", x + 2, y + 2, (w - 4) * row.progress / 100, h - 4, 4, 4)
    end
end

function ModeScreenUI:draw()
    local background = Kit.image("Resources/Images/ui/MenuScreen.png")
    self.quad = self.quad or love.graphics.newQuad(0, 0, 240, 240, background:getDimensions())
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(background, self.quad, 0, 0)
    love.graphics.setColor(1, 1, 1, 0.65)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    Kit.text(self.level.title, 120, 2, { size = 18 })
    Kit.text("How hard a ride?", 120, 24, { size = 11 })

    for i, row in ipairs(self.rows) do
        local selected = i == self.selected
        frame(row, selected)
        local mode = row.key and self.level.modes[row.key]
        if mode then
            local y = row.y
            Kit.text(Modes.name(row.key), row.x + 9, y + 6, { size = 17, width = 80, align = "left" })
            man(row.x + 88, y + 16)
            number(self.level:menCount(row.key), row.x + 97, y + 6)
            Kit.heart(row.x + 123, y + 11)
            number(mode.hearts, row.x + 140, y + 6)
            Kit.plate(row.x + 164, y + 12, mode.armor > 0 and "whole" or "gone")
            number(mode.armor, row.x + 179, y + 6)
            local note = mode.armor == 0 and "No armor"
                or mode.returns and "Armor: " .. mode.returns .. " plates can come back"
                or "Armor comes back"
            Kit.text(note, row.x + row.width / 2, y + 27, { size = 10, width = row.width })
        else
            Kit.text("Back to the level list", row.x + row.width / 2, row.y + 3, { size = 10, width = row.width })
        end
    end
    Kit.text("Arrows to choose. Crank (J) to confirm.", 120, 222, { size = 10 })
end

return ModeScreenUI
