-- The talk before Hà Tiên: a moving picture or map across the top, the words underneath.
-- F, or a push of the knob, goes on; holding it for a second skips to the level.
-- The lines and pictures are exported: see Lines.lua.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")
local Lines = require("Game.Levels.HaTienStory.Lines")

local Level = Kit.new(LevelEnum.HaTienStory, "Before Hà Tiên", "")

local ART = "Resources/Images/levels/hatien_story/"
local PICTURE_HEIGHT = 135
local LETTERS_PER_SECOND = 45
local SKIP_SECONDS = 1

-- Only the frames of the clip on screen are kept
local shown, frames = nil, {}
local function frame(clip, number)
    if shown ~= clip then shown, frames = clip, {} end
    if not frames[number] then
        frames[number] = love.graphics.newImage(string.format("%s%s_%03d.jpg", ART, clip, number))
    end
    return frames[number]
end

function Level:reset()
    self.line, self.lineTime, self.clipTime = 1, 0, 0
    self.holding, self.done = nil, false
    self.time = 10 -- no title card over the pictures
end

function Level:next()
    if self.line >= #Lines then
        self.done = true
        return
    end
    local before = Lines[self.line].clip
    self.line = self.line + 1
    self.lineTime = 0
    -- A clip that carries on into the next line does not start over
    if Lines[self.line].clip ~= before then self.clipTime = 0 end
    Sfx.play("step")
end

function Level:typed()
    return self.lineTime * LETTERS_PER_SECOND >= #Lines[self.line].text
end

function Level:step(dt)
    self.lineTime = self.lineTime + dt
    self.clipTime = self.clipTime + dt
    local down = love.keyboard.isDown("f") or InputManager:isKnobButtonHeld()
    if Kit.action() then
        self.holding = 0
        if self:typed() then self:next() else self.lineTime = 1000 end
    elseif down and self.holding then
        self.holding = self.holding + dt
        if self.holding >= SKIP_SECONDS then self.done = true end
    else
        self.holding = nil
    end
end

local update = Level.update
function Level:update(dt)
    update(self, dt)
    return self.done and LevelEnum.PhucAnhEscape or LevelEnum.Nothing
end

-- The first `count` characters of a UTF-8 string
local function head(text, count)
    local out = {}
    for character in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if #out >= count then break end
        out[#out + 1] = character
    end
    return table.concat(out)
end

function Level:paint()
    local line = Lines[self.line]
    Kit.set(0xe8dbbd)
    love.graphics.rectangle("fill", 0, 0, 240, 240)

    local number = math.floor(self.clipTime * Lines.fps)
    number = line.loop and number % line.frames + 1 or math.min(line.frames, number + 1)
    local picture = frame(line.clip, number)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(picture, 0, 0, 0, 240 / picture:getWidth(), PICTURE_HEIGHT / picture:getHeight())

    Kit.set(0x1f1915)
    love.graphics.rectangle("fill", 0, PICTURE_HEIGHT, 240, 2)
    Kit.text(line.when, 6, PICTURE_HEIGHT + 3, { size = 9, align = "left", color = Kit.color(0x6b5a45) })
    Kit.text(self.line .. " / " .. #Lines, 234, PICTURE_HEIGHT + 3, { size = 9, align = "right", color = Kit.color(0x6b5a45) })

    local y = PICTURE_HEIGHT + 17
    if line.who ~= "Narrator" then
        Kit.text(line.who, 6, y, { size = 12, align = "left", color = Kit.color(0xa8322a) })
        y = y + 15
    end
    Kit.text(head(line.text, math.floor(self.lineTime * LETTERS_PER_SECOND)), 6, y,
        { size = 12, width = 228, align = "left", color = Kit.color(0x1f1915) })
    Kit.text("F: next    hold F: skip", 234, 227, { size = 8, align = "right", color = Kit.color(0x6b5a45) })
end

return Level
