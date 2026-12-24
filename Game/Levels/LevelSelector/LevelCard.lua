-- A hold-to-confirm button drawn as a framed thumbnail.
-- The level selector shows its title and hold progress, so the card only draws itself.
local HoldTextButton = require("Game.UI.Button.HoldTextButton")
local LevelCard = setmetatable({}, HoldTextButton)
LevelCard.__index = LevelCard

local InputManager = require("Game.Input.InputManager")

LevelCard.WIDTH = 64
LevelCard.HEIGHT = 48

-- thumbnailQuad is optional: without it the card shows a "back" arrow
function LevelCard:new(title, frameImage, thumbnailImage, thumbnailQuad, onComplete)
    local instance = HoldTextButton.new(self, 0, 0, LevelCard.WIDTH, LevelCard.HEIGHT, onComplete, nil, title)
    instance.frameImage = frameImage
    instance.thumbnailImage = thumbnailImage
    instance.thumbnailQuad = thumbnailQuad
    instance.armed = false
    return instance
end

function LevelCard:update(dt)
    -- The hold that opened this screen must be released before it can pick a card
    if not self.armed then
        self.armed = not InputManager:isLeftRudderPressed()
        return
    end
    HoldTextButton.update(self, dt)
end

function LevelCard:draw(scale, offsetX, offsetY)
    love.graphics.push()
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale, scale)
    love.graphics.translate(self.x, self.y)

    if self.infocus then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", -4, -4, self.width + 8, self.height + 8, 5, 5)
        love.graphics.setColor(1, 200/255, 51/255, 1)
        love.graphics.rectangle("fill", -3, -3, self.width + 6, self.height + 6, 4, 4)
    end

    if self.thumbnailQuad then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(self.thumbnailImage, self.thumbnailQuad, 0, 0)
    else
        love.graphics.setColor(0.9, 0.9, 0.9, 1)
        love.graphics.rectangle("fill", 1, 1, self.width - 2, self.height - 2)
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.polygon("fill", 20, 24, 32, 14, 32, 34)
        love.graphics.rectangle("fill", 32, 21, 12, 6)
    end

    if not self.infocus then
        love.graphics.setColor(0, 0, 0, 0.35)
        love.graphics.rectangle("fill", 1, 1, self.width - 2, self.height - 2)
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.frameImage, 0, 0)
    love.graphics.pop()
end

return LevelCard
