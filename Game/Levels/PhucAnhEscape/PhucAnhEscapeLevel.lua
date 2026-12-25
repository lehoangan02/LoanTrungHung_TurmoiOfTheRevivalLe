-- Hà Tiên, 1785. Nguyễn Văn Trị carries Nguyễn Ánh in both arms, so you only control his legs, like
-- Tiny Turnip: one foot stays planted while the crank swings the other round it, and the button plants it.
-- Plant on land. Water and crocodiles cost a heart. Get north to the boat.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")

local Level = Kit.new(LevelEnum.PhucAnhEscape, "Hà Tiên, 1785",
    "One foot is planted. Crank to swing the other, F to step. Stay out of the water and reach the boat.")

local STEP = 22
Level.GOAL_Y = -560

-- Strips of land, from the start going north. Everything between them is water.
local BANKS = {
    { from = 90, to = -20 }, { from = -110, to = -170 }, { from = -270, to = -320 },
    { from = -420, to = -450 }, { from = -540, to = -640 },
}
-- Mud mounds that show a way across each stretch of water: x, y, radius
local MOUNDS = {
    { 128, -32, 11 }, { 116, -50, 11 }, { 124, -70, 11 }, { 142, -82, 11 }, { 136, -100, 11 },
    { 100, -184, 10 }, { 84, -198, 10 }, { 92, -218, 10 }, { 112, -228, 10 }, { 108, -248, 10 }, { 92, -260, 10 },
    { 140, -336, 9 }, { 158, -348, 9 }, { 154, -368, 9 }, { 136, -378, 9 }, { 118, -390, 9 }, { 120, -410, 9 },
    { 100, -466, 8 }, { 90, -484, 8 }, { 104, -500, 8 }, { 122, -510, 8 }, { 120, -530, 8 },
}
-- Crocodiles swim across the wider stretches: y, speed, where they start
local CROCS = { { -60, 18, 0 }, { -209, -24, 120 }, { -358, 26, 60 }, { -396, -30, 200 }, { -492, 34, 90 } }

function Level:reset()
    self.hearts = 3
    self.planted = { x = 120, y = 60 }
    self.angle = -math.pi / 2 -- from the planted foot to the free one
    self.camera = -110
    self.crocs = {}
    for _, spec in ipairs(CROCS) do
        table.insert(self.crocs, { y = spec[1], speed = spec[2], x = spec[3] })
    end
end

function Level:freeFoot()
    return self.planted.x + math.cos(self.angle) * STEP, self.planted.y + math.sin(self.angle) * STEP
end

function Level:isLand(x, y)
    for _, bank in ipairs(BANKS) do
        if y <= bank.from and y >= bank.to then return true end
    end
    for _, mound in ipairs(MOUNDS) do
        if Kit.distance(x, y, mound[1], mound[2]) <= mound[3] then return true end
    end
    return false
end

function Level:crocAt(x, y)
    for _, croc in ipairs(self.crocs) do
        if math.abs(y - croc.y) < 7 and math.abs(x - croc.x) < 20 then return croc end
    end
end

-- Put the swinging foot down. It becomes the planted one.
function Level:plant()
    local x, y = self:freeFoot()
    if x < 4 or x > 236 or not self:isLand(x, y) then
        Sfx.play("splash")
        self:hurt("Lost to the swamp")
        return false
    end
    self.angle = self.angle + math.pi
    self.planted.x, self.planted.y = x, y
    Sfx.play("step")
    if y <= Level.GOAL_Y then self:win("Away by boat!") end
    return true
end

function Level:step(dt)
    self.angle = self.angle + InputManager.crankTurn
    if Kit.action() then self:plant() end

    for _, croc in ipairs(self.crocs) do
        croc.x = croc.x + croc.speed * dt
        if croc.x > 270 then croc.x = -30 elseif croc.x < -30 then croc.x = 270 end
    end
    local fx, fy = self:freeFoot()
    if self:crocAt(fx, fy) or self:crocAt(self.planted.x, self.planted.y) then
        self:hurt("A crocodile!")
    end

    local goal = (self.planted.y + fy) / 2 - 150
    self.camera = self.camera + (goal - self.camera) * math.min(1, dt * 4)
end

local function palm(x, y, sway)
    Kit.set(0x3d5c4a)
    for i = -3, 3 do
        love.graphics.setLineWidth(3)
        love.graphics.line(x, y, x + i * 6 + sway, y - 16 + math.abs(i) * 4)
    end
    love.graphics.setLineWidth(1)
    Kit.set(0x655545)
    love.graphics.circle("fill", x, y, 3)
end

function Level:paint()
    local camera = self.camera
    Kit.set(0x314840)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
    love.graphics.push()
    love.graphics.translate(0, -camera)

    -- Ripples on the water
    Kit.set(0x4b7a5f)
    for i = 0, 60 do
        local y = camera + ((i * 37 - camera) % 240)
        local x = (i * 71 + math.floor(self.time * 6)) % 240
        love.graphics.line(x, y, x + 7, y)
    end
    for _, bank in ipairs(BANKS) do
        Kit.set(0x000000)
        love.graphics.rectangle("fill", -2, bank.to - 1, 244, bank.from - bank.to + 2)
        Kit.set(0x655545)
        love.graphics.rectangle("fill", 0, bank.to, 240, bank.from - bank.to)
        Kit.set(0x8a6f30)
        for i = 0, math.floor((bank.from - bank.to) / 6) do
            love.graphics.rectangle("fill", (i * 53) % 232, bank.to + i * 6, 6, 2)
        end
        -- Nipa palms along the edges of the banks
        for i = 0, 2 do
            palm(10 + i * 12, bank.to + 12 + i * 9, math.sin(self.time + i))
            palm(226 - i * 14, bank.to + 8 + i * 11, math.sin(self.time * 1.3 + i))
        end
    end
    for _, mound in ipairs(MOUNDS) do
        Kit.set(0x000000)
        love.graphics.circle("fill", mound[1], mound[2], mound[3] + 1)
        Kit.set(0x655545)
        love.graphics.circle("fill", mound[1], mound[2], mound[3])
        Kit.set(0x8a6f30)
        love.graphics.circle("fill", mound[1] - 2, mound[2] - 2, mound[3] / 3)
    end

    -- The boat
    Kit.set(0x000000)
    love.graphics.polygon("fill", 70, -590, 170, -590, 150, -566, 90, -566)
    Kit.set(0xb57c5e)
    love.graphics.polygon("fill", 73, -588, 167, -588, 149, -568, 91, -568)
    Kit.set(0xcdc6b9)
    love.graphics.polygon("fill", 120, -632, 120, -592, 152, -592)

    for _, croc in ipairs(self.crocs) do
        local way = croc.speed > 0 and 1 or -1
        Kit.set(0x000000)
        love.graphics.ellipse("fill", croc.x, croc.y, 19, 6)
        Kit.set(0x3d5c4a)
        love.graphics.ellipse("fill", croc.x, croc.y, 17, 4)
        love.graphics.rectangle("fill", croc.x + way * 14 - 6, croc.y - 2, 12, 4)
        Kit.set(0xf0c656)
        love.graphics.points(croc.x + way * 12, croc.y - 2)
    end

    local fx, fy = self:freeFoot()
    local px, py = self.planted.x, self.planted.y
    local mx, my = (px + fx) / 2, (py + fy) / 2
    Kit.set(0x000000)
    love.graphics.setLineWidth(5)
    love.graphics.line(mx, my - 4, px, py)
    love.graphics.line(mx, my - 4, fx, fy)
    love.graphics.setLineWidth(1)
    love.graphics.circle("fill", px, py, 4)
    love.graphics.circle("fill", fx, fy, 3)
    if self.safeFor <= 0 or math.floor(self.time * 10) % 2 == 0 then
        -- Nguyễn Văn Trị, and Nguyễn Ánh across his arms: dark, worn, muddy clothes
        Kit.set(0x000000)
        love.graphics.rectangle("fill", mx - 6, my - 18, 12, 16)
        Kit.set(0x3b302e)
        love.graphics.rectangle("fill", mx - 5, my - 11, 10, 8)
        Kit.set(0xd3b988)
        love.graphics.rectangle("fill", mx - 3, my - 17, 6, 6)
        Kit.set(0x000000)
        love.graphics.rectangle("fill", mx - 12, my - 13, 24, 7)
        Kit.set(0x483b4f)
        love.graphics.rectangle("fill", mx - 11, my - 12, 17, 5)
        Kit.set(0xd3b988)
        love.graphics.rectangle("fill", mx + 6, my - 12, 5, 5)
    end
    -- A ring where the free foot would land, over the carried man: pale on land, red over water
    Kit.set(self:isLand(fx, fy) and 0xfdf197 or 0xd9452a)
    love.graphics.circle("line", fx, fy, 6)
    love.graphics.circle("fill", fx, fy, 2)
    love.graphics.pop()

    -- How far to go
    local done = math.max(0, math.min(1, (60 - py) / (60 - Level.GOAL_Y)))
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 6, 8, 6, 82)
    Kit.set(0xf0c656)
    love.graphics.rectangle("fill", 7, 9 + 80 * (1 - done), 4, 80 * done)
end

return Level
