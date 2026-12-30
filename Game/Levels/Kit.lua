-- What the newer levels share: a 240x240 canvas, a title card, hearts, the win and lose banners and
-- going on to the next level. A level with modes (see Modes.lua) also has armor. A level file is:
--
--     local Level = Kit.new(LevelEnum.ThiNai, "Thị Nại, 1801", "what to do")
--     function Level:reset() end      -- set up (or start again)
--     function Level:step(dt) end     -- play, until self:win() or self:lose()
--     function Level:paint() end      -- draw in 240x240 coordinates
--     return Level
--
-- A level with modes sets Level.modes and calls self:equip() in reset() instead of setting hearts, has
-- menCount(key) for the screen that asks, and may have hitPoint() for where sparks fly. It starts no action on the
-- button while self.holdOver is set.
local Level = require("Game.Levels.Level")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local FontLoader = require("Game.Fonts.FontLoader")
local Sfx = require("Game.Audio.Sfx")
local GodMode = require("Game.Debug.GodMode")
local Modes = require("Game.Levels.Modes")

local Kit = {}

local fonts = {}
local function font(name, size)
    local key = (FontLoader.choice or name) .. size
    fonts[key] = fonts[key] or FontLoader:getInstance():loadFont(name, size)
    return fonts[key]
end

-- Where the middle of the tall letters is, in pixels below the top of the line. Fonts differ in this, and in whether H or
-- h is taller, so it is read once off a drawn "Hh" for each font.
local middles = setmetatable({}, { __mode = "k" })
local function middleOf(face)
    if not middles[face] then
        local wide, high = face:getWidth("Hh") + 4, face:getHeight() + 4
        local canvas = love.graphics.newCanvas(wide, high, { dpiscale = 1 })
        love.graphics.push("all")
        love.graphics.reset()
        love.graphics.setCanvas(canvas)
        love.graphics.setFont(face)
        love.graphics.print("Hh", 0, 0)
        love.graphics.pop()
        local data, top, bottom = canvas:newImageData(), nil, nil
        for y = 0, high - 1 do
            for x = 0, wide - 1 do
                local _, _, _, alpha = data:getPixel(x, y)
                if alpha > 0.5 then top, bottom = top or y, y + 1 end
            end
        end
        middles[face] = top and (top + bottom) / 2 or face:getHeight() / 2
    end
    return middles[face]
end

-- Text in 240x240 coordinates. options: size, font, align ("left", "center", "right"), color, width, middle (y is the
-- middle of the tall letters, not the top of the line)
function Kit.text(text, x, y, options)
    options = options or {}
    -- Fonts are loaded at the size they end up on screen, so they stay sharp
    local scale = Kit.scale or 1
    local face = font(options.font or "Itim", math.floor((options.size or 12) * scale))
    local width = options.width or 232
    local align = options.align or "center"
    local left = align == "center" and x - width / 2 or align == "right" and x - width or x
    if options.middle then y = math.floor(y * scale - middleOf(face) + 0.5) / scale end
    love.graphics.setFont(face)
    love.graphics.setColor(options.color or { 0, 0, 0, 1 })
    love.graphics.push()
    love.graphics.translate(left, y)
    love.graphics.scale(1 / scale)
    love.graphics.printf(text, 0, 0, width * scale, align)
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

-- How wide a line of text is drawn, in the 240x240 coordinates
function Kit.textWidth(text, size)
    local scale = Kit.scale or 1
    return font("Itim", math.floor(size * scale)):getWidth(text) / scale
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

-- Armor takes a hit before hearts do, a plate at a time. With no hit for MEND_FIRST seconds a plate comes back, and
-- another every MEND_NEXT after it.
local MEND_FIRST, MEND_NEXT = 8, 4
local SPARKS = 0.3 -- seconds that the sparks off a plate last

-- A heart 12 wide, its top left near (x, y + 5)
function Kit.heart(x, y)
    Kit.set(0x000000)
    love.graphics.polygon("fill", x - 1, y + 3, x + 3, y, x + 6, y + 3, x + 9, y, x + 13, y + 3, x + 6, y + 13)
    Kit.set(0x9d4e3d)
    love.graphics.polygon("fill", x + 1, y + 4, x + 3, y + 2, x + 6, y + 5, x + 9, y + 2, x + 11, y + 4, x + 6, y + 10)
end

local PLATE = { 0, 0, 11, 0, 11, 6, 5.5, 10, 0, 6 }

-- A small steel plate, 11 by 10. "whole"; "lost", dark, and filled from the bottom by `fill` (0 to 1) as it comes
-- back; "gone": it cannot come back, so only a cross is left where it was.
function Kit.plate(x, y, state, fill)
    love.graphics.push()
    love.graphics.translate(x, y)
    if state == "gone" then
        love.graphics.setLineWidth(1.5)
        Kit.set(0x3a2e24, 0.65)
        love.graphics.line(3, 2, 8, 7)
        love.graphics.line(8, 2, 3, 7)
    else
        Kit.set(state == "whole" and 0xc4ced4 or 0x4a443c)
        love.graphics.polygon("fill", PLATE)
        if state == "whole" then
            Kit.set(0xffffff)
            love.graphics.rectangle("fill", 2, 1.5, 7, 1.5)
            Kit.set(0x7b878f)
            love.graphics.polygon("fill", 1.5, 5.5, 9.5, 5.5, 5.5, 8.5)
        elseif fill and fill > 0 then
            -- Not as bright as a whole one, so it does not pass for one before it is
            Kit.set(0x8fa4b0)
            local top = 10 * (1 - math.min(1, fill))
            if top >= 6 then
                local half = 5.5 * (10 - top) / 4
                love.graphics.polygon("fill", 5.5 - half, top, 5.5 + half, top, 5.5, 10)
            else
                love.graphics.polygon("fill", 0, top, 11, top, 11, 6, 5.5, 10, 0, 6)
            end
        end
        love.graphics.setLineWidth(1)
        Kit.set(0x000000)
        love.graphics.polygon("line", PLATE)
    end
    love.graphics.setLineWidth(1)
    love.graphics.pop()
end

-- Sparks thrown off a plate at (x, y). age: seconds since the hit.
local function sparks(x, y, age)
    local t = age / SPARKS
    for i = 0, 8 do
        local a = i * 0.7 + 0.3
        local from, to = 5 + 17 * t, 5 + 17 * t + (i % 3 + 2) * 3 * (1 - t)
        local dx, dy = math.cos(a), math.sin(a)
        love.graphics.setLineWidth(3)
        Kit.set(0x000000, 1 - t)
        love.graphics.line(x + dx * from, y + dy * from, x + dx * to, y + dy * to)
        love.graphics.setLineWidth(1.5)
        Kit.set(i % 2 == 0 and 0xffffff or 0xffd23a, 1 - t * t)
        love.graphics.line(x + dx * from, y + dy * from, x + dx * to, y + dy * to)
    end
    love.graphics.setLineWidth(1)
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
        -- Which mode: kept on Retry and on a restart from the pause menu, else asked for
        local keep = self.retrying or self.keepMode
        self.keepMode, self.choosing, self.holdOver = nil, nil, nil
        if self.modes and not keep then
            self.mode = Modes.force or Modes.load()
            if not Modes.force then
                local ModeScreenUI = require("Game.UI.ModeScreenUI")
                self.choosing = ModeScreenUI.new(self, function(key) self:pick(key) end)
            end
        end
        self:start()
        self.retrying = false
    end

    -- From the beginning of a ride
    function self:start()
        self.time = 0
        self.isWon, self.isLost = false, false
        self.shakeAmount = 0
        self.message, self.messageTime = nil, 0
        self.hearts = nil -- set in reset() for a level with lives
        self.safeFor = 0
        self.sparked = nil
        love.math.setRandomSeed(self.id * 1000 + 1) -- the same level every time
        self:reset()
    end

    -- The answer from the mode screen. nil: back to the level list.
    function self:pick(key)
        if not key then
            self.leaving = LevelEnum.LevelSelector
            return
        end
        self.mode, self.choosing = key, nil
        Modes.save(key)
        self:start()
        self.holdOver = true -- a button that is already down does not start a ride
    end

    -- Full hearts and armor for the mode
    function self:equip()
        local mode = self.modes[self.mode or Modes.default]
        self.hearts, self.maxHearts = mode.hearts, mode.hearts
        self.armor, self.maxArmor, self.returns = mode.armor, mode.armor, mode.returns
        self.wait, self.waitFor = 0, MEND_FIRST
    end

    -- Plates come back while nothing hits
    function self:mendArmor(dt)
        if not self.armor or self.armor >= self.maxArmor or self.returns == 0 then return end
        self.wait = self.wait - dt
        if self.wait > 0.0001 then return end
        self.armor = self.armor + 1
        if self.returns then self.returns = self.returns - 1 end
        self.wait, self.waitFor = self.wait + MEND_NEXT, MEND_NEXT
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

    -- Lose a plate of armor, or with none left a heart, with a moment of safety after it. In god mode both stay.
    function self:hurt(banner)
        if self.safeFor > 0 or self.isWon or self.isLost then return false end
        local plated = (self.armor or 0) > 0
        if not GodMode.on then
            if plated then self.armor = self.armor - 1 else self.hearts = self.hearts - 1 end
        end
        if self.armor then self.wait, self.waitFor = MEND_FIRST, MEND_FIRST end
        self.safeFor = 1.5
        self:shake(3)
        self.sparked = plated and self.time or nil
        Sfx.play(plated and "clang" or "thud")
        if self.hearts <= 0 then self:lose(banner) end
        return true
    end

    function self:update(dt)
        self.time = self.time + dt
        self.shakeAmount = math.max(0, self.shakeAmount - dt * 10)
        self.messageTime = self.messageTime - dt
        if self.choosing then
            self.choosing:update(dt)
            local leaving = self.leaving
            self.leaving = nil
            return leaving or LevelEnum.Nothing
        end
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
            self:mendArmor(dt)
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
        if self.choosing then
            self.choosing:draw()
            love.graphics.setScissor()
            love.graphics.pop()
            love.graphics.setFont(previousFont)
            return
        end
        love.graphics.push()
        local wobble = math.sin(self.time * 70) * self.shakeAmount
        love.graphics.translate(wobble, -wobble)
        love.graphics.setColor(1, 1, 1, 1)
        self:paint()
        if self.sparked and self.time - self.sparked < SPARKS and self.hitPoint then
            local x, y = self:hitPoint()
            sparks(x, y, self.time - self.sparked)
        end
        love.graphics.pop()

        for i = 1, self.hearts or 0 do
            Kit.heart(BASE_W - 14 * i, 5)
        end
        -- The plates, in a row under the hearts and laid out from the same side
        for i = 1, self.armor and self.maxArmor or 0 do
            local state, fill = "whole", nil
            if i > self.armor then
                state = (not self.returns or i <= self.armor + self.returns) and "lost" or "gone"
                if state == "lost" and i == self.armor + 1 then fill = 1 - self.wait / self.waitFor end
            end
            Kit.plate(BASE_W - 3 - 13 * i, 20, state, fill)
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

        -- Which mode the ride was on, under the banner
        if self.modes and self.shown then
            love.graphics.push()
            love.graphics.translate(offsetX, offsetY)
            love.graphics.scale(scale, scale)
            Kit.set(0x000000, 0.75)
            love.graphics.rectangle("fill", 92, 221, 56, 15, 4, 4)
            Kit.text(Modes.name(self.mode), 120, 221, { size = 10, width = 56, color = Kit.color(0xfdf6e3) })
            love.graphics.pop()
        end
    end

    function self:unload()
    end

    return self
end

return Kit
