-- The ending, when Nguyễn Ánh wins. The board's two sets of sketches, one after the other: six pages of
-- flags (Gia Long, his backers, the tricolour) and then eight pages of the gunboat at the door.
-- F, or a push of the knob, turns to the next page; each page also turns by itself.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.Ending, "Gia Long, 1802", "Press F to turn the page.")

local PAGE_SECONDS = 4
local COUNTRY = { 70, 30, 120, 24, 170, 40, 150, 66, 118, 84, 132, 118, 170, 150, 176, 190, 130, 224, 96, 232,
    112, 200, 140, 176, 130, 146, 100, 118, 92, 86, 62, 62 } -- a rough outline of Vietnam

local function fill(colour, x, y, w, h)
    Kit.set(colour)
    love.graphics.rectangle("fill", x or 0, y or 0, w or 240, h or 240)
end

local function throne()
    fill(0x9d4e3d)
    Kit.set(0x000000)
    love.graphics.polygon("fill", 58, 200, 72, 60, 168, 60, 182, 200)
    Kit.set(0xf0c656)
    love.graphics.polygon("fill", 62, 198, 75, 63, 165, 63, 178, 198)
    Kit.set(0x000000)
    love.graphics.polygon("fill", 92, 180, 104, 104, 136, 104, 148, 180)
    Kit.set(0xd98c46)
    love.graphics.polygon("fill", 95, 178, 106, 107, 134, 107, 145, 178)
    Kit.set(0x000000)
    love.graphics.circle("fill", 120, 92, 17)
    Kit.set(0xd3b988)
    love.graphics.circle("fill", 120, 92, 15)
    fill(0x000000, 100, 66, 40, 13)
    Kit.set(0x000000)
    love.graphics.circle("fill", 114, 90, 2)
    love.graphics.circle("fill", 126, 90, 2)
    love.graphics.line(112, 100, 128, 100)
    Kit.text("Gia Long", 120, 206, { size = 16, color = { 1, 1, 1, 1 } })
end

local function fleurDeLis(x, y, s)
    Kit.set(0xf0c656)
    love.graphics.ellipse("fill", x, y - 6 * s, 5 * s, 14 * s)
    love.graphics.ellipse("fill", x - 10 * s, y, 4 * s, 9 * s)
    love.graphics.ellipse("fill", x + 10 * s, y, 4 * s, 9 * s)
    love.graphics.rectangle("fill", x - 13 * s, y + 6 * s, 26 * s, 4 * s)
    love.graphics.polygon("fill", x - 7 * s, y + 18 * s, x, y + 8 * s, x + 7 * s, y + 18 * s)
end

-- The three backers: a Siamese elephant, the Bourbon lily and a Manchu dragon
local function emblem(which, x, y)
    Kit.set(0x000000)
    love.graphics.circle("fill", x, y, 32)
    Kit.set(({ 0x9d4e3d, 0x5a6e89, 0xd98c46 })[which])
    love.graphics.circle("fill", x, y, 30)
    if which == 1 then
        Kit.set(0xffffff)
        love.graphics.ellipse("fill", x - 2, y, 16, 11)
        love.graphics.circle("fill", x + 12, y - 5, 8)
        love.graphics.rectangle("fill", x + 17, y - 4, 4, 17)
        for i = -12, 6, 6 do love.graphics.rectangle("fill", x + i, y + 7, 4, 10) end
    elseif which == 2 then
        fleurDeLis(x, y - 3, 1)
    else
        Kit.set(0x314840)
        love.graphics.setLineWidth(6)
        love.graphics.line(x - 18, y + 14, x - 4, y + 2, x - 14, y - 10, x + 2, y - 18, x + 14, y - 6, x + 6, y + 10, x + 20, y + 16)
        love.graphics.setLineWidth(1)
        love.graphics.circle("fill", x - 17, y + 13, 7)
    end
end

local function tricolour(x, y, w, h)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", x - 2, y - 2, w + 4, h + 4)
    fill(0x3a4a8e, x, y, w / 3, h)
    fill(0x000000, x + w / 3, y, w / 3, h)
    fill(0xb0302a, x + 2 * w / 3, y, w / 3, h)
end

-- Each page gets the seconds it has been showing
local PAGES = {
    -- Flags
    function(t) -- a blank page pushes up to Gia Long on his throne
        throne()
        fill(0xfdf6e3, 0, -math.min(1, math.max(0, t - 0.6) / 1.2) * 240, 240, 240)
    end,
    function(t) -- half of it pushes down to show who stood behind him
        throne()
        local down = math.min(1, t / 1.2) * 120
        Kit.set(0xfdf6e3)
        love.graphics.rectangle("fill", 0, down - 120, 240, 120)
        for i = 1, 3 do emblem(i, 40 + (i - 1) * 80, down - 60) end
    end,
    function(t) -- the roulette
        fill(0x314840)
        local spin = math.min(1, t / 2.5)
        local turned = 9 * (1 - (1 - spin) ^ 3) + 1 -- comes to rest on the lily, the second emblem
        for i = -1, 4 do
            local place = (i - turned) % 6 - 2
            emblem((i + 1) % 3 + 1, 120 + place * 80, 110)
        end
        Kit.set(0xffffff)
        love.graphics.polygon("fill", 112, 62, 128, 62, 120, 76)
        if spin >= 1 then Kit.text("Pháp", 120, 170, { size = 16, color = { 1, 1, 1, 1 } }) end
    end,
    function(t) -- it breaks into the three colours
        fill(0x314840)
        if t < 1 then
            emblem(2, 120 + math.sin(t * 60) * t * 4, 110)
        else
            local open = math.min(1, (t - 1) * 1.5)
            tricolour(120 - 60 * open, 110 - 40 * open, 120 * open, 80 * open)
        end
    end,
    function(t) -- blood drips and the flag grows
        fill(0x314840)
        local grow = 1 + math.min(1, t / 3)
        tricolour(120 - 45 * grow, 100 - 30 * grow, 90 * grow, 60 * grow)
        Kit.set(0x8a1f1f)
        for i = 0, 6 do
            local x = 40 + i * 27
            local length = math.max(0, t - (i * 37 % 10) / 10) * (14 + i * 31 % 17)
            love.graphics.rectangle("fill", x, 0, 5, length)
            love.graphics.circle("fill", x + 2.5, length, 4)
        end
    end,
    function(t) -- and shrinks into the corner of a yellow flag
        fill(0xf0c656)
        local k = math.min(1, t / 2)
        tricolour(30 * (1 - k) + 8 * k, 40 * (1 - k) + 8 * k, 180 * (1 - k) + 72 * k, 120 * (1 - k) + 48 * k)
    end,
    -- Gunboat
    "gunboat", "turning", "map", "door", "shell", "hit", "open", "fast",
}

local function gunboat(x, y, turn, stretch)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(turn)
    love.graphics.scale(stretch)
    Kit.set(0x000000)
    love.graphics.polygon("fill", -72, -4, 82, -4, 58, 24, -56, 24)
    Kit.set(0x655545)
    love.graphics.polygon("fill", -68, -2, 76, -2, 56, 22, -54, 22)
    Kit.set(0x000000)
    for _, gun in ipairs({ -40, 4, 40 }) do
        love.graphics.rectangle("fill", gun - 9, -14, 18, 10)
        love.graphics.rectangle("fill", gun, -12, 22, 4)
    end
    love.graphics.rectangle("fill", -16, -34, 9, 30)
    love.graphics.line(22, -4, 22, -52)
    love.graphics.pop()
end

local function country()
    love.graphics.setColor(Kit.color(0xd3b988))
    for _, triangle in ipairs(love.math.triangulate(COUNTRY)) do love.graphics.polygon("fill", triangle) end
    Kit.set(0x000000)
    love.graphics.polygon("line", COUNTRY)
end

local function door(open)
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 62, 40, 116, 160)
    fill(0xfdf6e3, 66, 44, 108, 156)
    for side = -1, 1, 2 do
        -- A leaf narrows towards its hinge as it swings away
        local width = 54 * (1 - open * 0.8)
        local x = side < 0 and 66 or 174 - width
        fill(0x000000, x, 44, width, 156)
        fill(0x8a6f30, x + 1, 45, math.max(0, width - 2), 154)
        Kit.set(0xf0c656)
        love.graphics.circle("fill", side < 0 and x + width - 7 or x + 7, 124, 3)
    end
end

local function speedLines(t)
    Kit.set(0x000000, 0.7)
    for i = 0, 23 do
        local a = i * math.pi / 12 + math.floor(t * 12) % 2 * 0.07
        love.graphics.polygon("fill", 120 + math.cos(a) * 92, 120 + math.sin(a) * 92,
            120 + math.cos(a - 0.03) * 180, 120 + math.sin(a - 0.03) * 180,
            120 + math.cos(a + 0.03) * 180, 120 + math.sin(a + 0.03) * 180)
    end
end

local GUN = {
    gunboat = function(t)
        fill(0x8ea3b8)
        fill(0x3a4a6e, 0, 150, 240, 90)
        gunboat(math.min(120, -80 + t * 110), 130, 0, 1)
    end,
    turning = function(t)
        fill(0x3a4a6e)
        local k = math.min(1, t / 2.5)
        if k < 0.75 then
            gunboat(120, 120, k / 0.75 * math.pi / 2 + math.pi * 2 * k, 1)
        else
            country()
        end
    end,
    map = function()
        fill(0x3a4a6e)
        country()
    end,
    door = function(t)
        fill(0x3a4a6e)
        country()
        love.graphics.push()
        love.graphics.translate(120, 200)
        love.graphics.scale(1, math.min(1, t))
        love.graphics.translate(-120, -200)
        door(0)
        love.graphics.pop()
    end,
    shell = function(t)
        fill(0x3a4a6e)
        country()
        door(0)
        local k = math.min(1, t / 1.5)
        Kit.set(0x000000)
        love.graphics.circle("fill", 120, 120, 70 - 58 * k)
        Kit.set(0x858187)
        love.graphics.circle("fill", 120, 120, 64 - 54 * k)
    end,
    hit = function(t)
        fill(0x3a4a6e)
        door(0)
        Kit.set(0xf0c656)
        local r = 20 + math.min(1, t) * 40
        for i = 0, 9 do
            local a = i * math.pi / 5
            love.graphics.polygon("fill", 120, 120, 120 + math.cos(a) * r, 120 + math.sin(a) * r,
                120 + math.cos(a + 0.35) * r * 0.5, 120 + math.sin(a + 0.35) * r * 0.5)
        end
    end,
    open = function(t)
        fill(0x3a4a6e)
        door(math.min(1, t * 2))
    end,
    fast = function(t)
        fill(0xfdf6e3)
        gunboat(120 + math.sin(t * 40) * 2, 120, 0, 1)
        speedLines(t)
    end,
}

function Level:reset()
    self.page = 1
    self.pageTime = 0
end

function Level:turn()
    if self.page == #PAGES then
        self:win("The End")
        return
    end
    self.page = self.page + 1
    self.pageTime = 0
    local name = PAGES[self.page]
    if name == "hit" then
        Sfx.play("boom")
        self:shake(4)
    elseif name == "fast" then Sfx.play("roar")
    else Sfx.play("step") end
end

function Level:step(dt)
    self.pageTime = self.pageTime + dt
    -- A short wait, so one press cannot skip two pages
    if (Kit.action() and self.pageTime > 0.3) or self.pageTime > PAGE_SECONDS then self:turn() end
end

Level.PAGES = #PAGES

function Level:paint()
    local page = PAGES[self.page]
    if type(page) == "string" then page = GUN[page] end
    page(self.pageTime)
end

return Level
