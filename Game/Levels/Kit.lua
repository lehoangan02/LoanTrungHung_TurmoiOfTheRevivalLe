-- What the newer levels share: a 240x240 canvas, a title card, hearts, the win and lose banners and
-- going on to the next level. A level file is:
--
--     local Level = Kit.new(LevelEnum.ThiNai, "Thị Nại, 1801", "what to do")
--     function Level:reset() end      -- set up (or start again)
--     function Level:step(dt) end     -- play, until self:win() or self:lose()
--     function Level:paint() end      -- draw in 240x240 coordinates
--     return Level
local Level = require("Game.Levels.Level")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local FontLoader = require("Game.Fonts.FontLoader")
local Sfx = require("Game.Audio.Sfx")
local GodMode = require("Game.Debug.GodMode")

local Kit = {}

local fonts = {}
local function font(name, size)
    local key = (FontLoader.choice or name) .. size
    fonts[key] = fonts[key] or FontLoader:getInstance():loadFont(name, size)
    return fonts[key]
end

-- Text in 240x240 coordinates. options: size, font, align ("left", "center", "right"), color, width
function Kit.text(text, x, y, options)
    options = options or {}
    -- Fonts are loaded at the size they end up on screen, so they stay sharp
    local scale = Kit.scale or 1
    local face = font(options.font or "Itim", math.floor((options.size or 12) * scale))
    local width = options.width or 232
    local align = options.align or "center"
    local left = align == "center" and x - width / 2 or align == "right" and x - width or x
    love.graphics.setFont(face)
    love.graphics.setColor(options.color or { 0, 0, 0, 1 })
    love.graphics.push()
    love.graphics.translate(left, y)
    love.graphics.scale(1 / scale)
    love.graphics.printf(text, 0, 0, width * scale, align)
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

local images = {}
function Kit.image(path)
    if not images[path] then
        images[path] = love.graphics.newImage(path)
        images[path]:setFilter("nearest", "nearest")
    end
    return images[path]
end

function Kit.color(hex, alpha)
    return { math.floor(hex / 65536) / 255, math.floor(hex / 256) % 256 / 255, hex % 256 / 255, alpha or 1 }
end

function Kit.set(hex, alpha)
    love.graphics.setColor(Kit.color(hex, alpha))
end

function Kit.distance(x1, y1, x2, y2)
    return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
end

-- F, J-free: the action button is F or a push of the knob, because J and K turn the crank
function Kit.action()
    return InputManager:isEventFKeyPressed() or InputManager:isEventKY040ButtonPressed()
end

-- The GOD sign, in the bottom left corner, while god mode is on
function Kit.godSign()
    Kit.set(0x000000, 0.8)
    love.graphics.rectangle("fill", 6, 220, 30, 13, 3, 3)
    Kit.text("GOD", 21, 221, { size = 9, width = 30, color = Kit.color(0xfdf6e3) })
end

function Kit.new(levelEnum, title, hint)
    local self = setmetatable({ id = levelEnum, title = title, hint = hint }, { __index = Level })

    function self:load()
        local WinScreenUI = require("Game.UI.WinScreenUI")
        local LostScreenUI = require("Game.UI.LostScreenUI")
        self.winScreen = WinScreenUI.new(function()
            local LevelList = require("Game.Levels.LevelList")
            require("Game.GameManager"):loadLevel(LevelList.next(self.id))
        end)
        self.lostScreen = LostScreenUI.new(function()
            self.retrying = true -- a level can start further on after a loss: see reset() in ThangLongLevel.lua
            require("Game.GameManager"):loadLevel(self.id)
        end)
        self.time = 0
        self.isWon, self.isLost = false, false
        self.shakeAmount = 0
        self.message, self.messageTime = nil, 0
        self.hearts = nil -- set in reset() for a level with lives
        self.safeFor = 0
        love.math.setRandomSeed(self.id * 1000 + 1) -- the same level every time
        self:reset()
        self.retrying = false
    end

    function self:shake(amount)
        self.shakeAmount = math.max(self.shakeAmount, amount)
    end

    -- A line of text in the middle of the screen for a moment
    function self:say(message, seconds)
        self.message, self.messageTime = message, seconds or 2
    end

    function self:win(banner)
        if self.isWon or self.isLost then return end
        self.isWon, self.endedAt = true, self.time
        self.banner = banner or "You Won!"
    end

    function self:lose(banner)
        if self.isWon or self.isLost then return end
        self.isLost, self.endedAt = true, self.time
        self.banner = banner or "You Lost!"
        Sfx.play("boom")
    end

    -- Lose one heart, with a moment of safety after it. In god mode the heart stays.
    function self:hurt(banner)
        if self.safeFor > 0 or self.isWon or self.isLost then return false end
        if not GodMode.on then self.hearts = self.hearts - 1 end
        self.safeFor = 1.5
        self:shake(3)
        Sfx.play("thud")
        if self.hearts <= 0 then self:lose(banner) end
        return true
    end

    function self:update(dt)
        self.time = self.time + dt
        self.shakeAmount = math.max(0, self.shakeAmount - dt * 10)
        self.messageTime = self.messageTime - dt
        if self.isWon or self.isLost then
            -- The banner drops a second after the end, once the player has seen what happened
            if not self.shown and self.time - self.endedAt > 1 then
                self.shown = true
                if self.isWon then self.winScreen:trigger(self.banner, "Next Level")
                else self.lostScreen:trigger(self.banner, "Retry") end
            end
            self.winScreen:update(dt)
            self.lostScreen:update(dt)
        else
            self.shown = false
            self.safeFor = math.max(0, self.safeFor - dt)
            self:step(dt)
        end
        return LevelEnum.Nothing
    end

    function self:draw(windowWidth, windowHeight)
        local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")
        local scale, fontScale, offsetX, offsetY = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
        Kit.scale = scale
        local previousFont = love.graphics.getFont()

        love.graphics.push()
        love.graphics.translate(offsetX, offsetY)
        love.graphics.scale(scale, scale)
        love.graphics.setScissor(offsetX, offsetY, BASE_W * scale, BASE_H * scale)
        love.graphics.push()
        local wobble = math.sin(self.time * 70) * self.shakeAmount
        love.graphics.translate(wobble, -wobble)
        love.graphics.setColor(1, 1, 1, 1)
        self:paint()
        love.graphics.pop()

        for i = 1, self.hearts or 0 do
            local x = BASE_W - 14 * i
            Kit.set(0x000000)
            love.graphics.polygon("fill", x - 1, 8, x + 3, 5, x + 6, 8, x + 9, 5, x + 13, 8, x + 6, 18)
            Kit.set(0x9d4e3d)
            love.graphics.polygon("fill", x + 1, 9, x + 3, 7, x + 6, 10, x + 9, 7, x + 11, 9, x + 6, 15)
        end
        if GodMode.on and self.hearts then Kit.godSign() end

        -- Title card, then the hint, both fading away
        local alpha = math.min(1, 3.5 - self.time)
        if alpha > 0 then
            Kit.set(0xfdf6e3, alpha * 0.92)
            love.graphics.rectangle("fill", 8, 24, BASE_W - 16, 52, 6, 6)
            Kit.text(self.title, BASE_W / 2, 26, { size = 18, color = { 0, 0, 0, alpha } })
            Kit.text(self.hint, BASE_W / 2, 50, { size = 9, width = 216, color = { 0, 0, 0, alpha } })
        end
        if self.messageTime > 0 and self.message then
            Kit.set(0x000000, 0.75)
            love.graphics.rectangle("fill", 8, 200, BASE_W - 16, 32, 5, 5)
            Kit.text(self.message, BASE_W / 2, 203, { size = 10, width = 216, color = { 1, 1, 1, 1 } })
        end
        love.graphics.setScissor()
        love.graphics.pop()
        love.graphics.setFont(previousFont)

        for _, screen in ipairs({ self.winScreen, self.lostScreen }) do
            love.graphics.push()
            love.graphics.origin()
            love.graphics.translate(offsetX, offsetY)
            love.graphics.scale(scale, scale)
            screen:draw(scale, fontScale, offsetX, offsetY)
            love.graphics.pop()
        end
    end

    function self:unload()
    end

    return self
end

return Kit
