-- The ten scenes of the rhythm level, in the order of the board. See Scene.lua for what each provides.
local Scene = require("Game.Levels.MusicGroove.Scenes.Scene")
local Kit = require("Game.Levels.Kit")
local Sfx = require("Game.Audio.Sfx")

-- The handoff warns that the board's label, "Thăng Long Chinatown", can read as a joke about Chinese
-- people today. Until that is decided, the mound carries its historical name.
local MOUND_LABEL = "Gò Đống Đa"

local function scene(fields)
    local made = setmetatable(fields, Scene)
    made.__index = made
    return made
end

local function sky(colour)
    Kit.set(colour)
    love.graphics.rectangle("fill", 0, 0, 240, 240)
end

local function sprite(name, frames, frame, x, y, scale)
    local image = Kit.image("Resources/Images/MusicGroove/Generals/" .. name .. ".png")
    local width = image:getWidth() / frames
    local quad = love.graphics.newQuad(frame * width, 0, width, image:getHeight(), image:getDimensions())
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, quad, x, y, 0, scale, scale, width / 2, image:getHeight() / 2)
end

-- One general: body, head and (for Sầm) a hat
local function general(who, x, y, frame, scale)
    sprite(who .. "Body", 2, frame % 2, x, y + 46 * scale, scale)
    sprite(who .. "Head", 3, frame % 3, x, y, scale)
    sprite(who .. "Hat", 1, 0, x, y - 30 * scale, scale)
end

local function man(x, y, coat, lying)
    love.graphics.push()
    love.graphics.translate(x, y)
    if lying then love.graphics.rotate(math.pi / 2) end
    Kit.set(0x000000)
    love.graphics.rectangle("fill", -5, -10, 10, 20)
    Kit.set(coat)
    love.graphics.rectangle("fill", -4, -2, 8, 9)
    Kit.set(0xd3b988)
    love.graphics.rectangle("fill", -3, -9, 6, 6)
    love.graphics.pop()
end

local function dragon(x, y, size, colour, phase, curl)
    for i = 14, 0, -1 do
        local a = i * curl + phase * 0.3
        local px, py = x + math.cos(a) * size * (1 + i / 20), y + math.sin(a) * size * (1 + i / 20)
        Kit.set(0x000000)
        love.graphics.circle("fill", px, py, size * (0.32 - i * 0.014) + 1)
        Kit.set(colour)
        love.graphics.circle("fill", px, py, size * (0.32 - i * 0.014))
    end
    local hx, hy = x + math.cos(phase * 0.3) * size, y + math.sin(phase * 0.3) * size
    Kit.set(0xf0c656)
    love.graphics.circle("fill", hx, hy, size * 0.14)
    Kit.set(0x000000)
    love.graphics.circle("fill", hx, hy, math.max(1, size * 0.06))
end

local gongs = scene({})
function gongs:update(dt, beat)
    self.beat = beat
    if math.floor(beat / 2) ~= self.struck then
        self.struck = math.floor(beat / 2)
        Sfx.play("gong")
    end
end
function gongs:start() self.beat, self.struck = 0, nil end
function gongs:draw()
    sky(0x3b302e)
    for i = 0, 2 do
        local swell = math.max(0, 1 - (self.beat % 2)) * ((math.floor(self.beat / 2) % 3 == i) and 6 or 0)
        local x = 50 + i * 70
        Kit.set(0x000000)
        love.graphics.circle("fill", x, 90, 31 + swell)
        Kit.set(0xb57c5e)
        love.graphics.circle("fill", x, 90, 29 + swell)
        Kit.set(0x8a6f30)
        love.graphics.circle("line", x, 90, 20 + swell)
        Kit.set(0xf0c656)
        love.graphics.circle("fill", x, 90, 7 + swell / 2)
    end
end

local generals = scene({ captions = { { beat = 0, text = "Tôn Sĩ Nghị" }, { beat = 8, text = "Sầm Nghi Đống" } } })
function generals:start() self.beat = 0 end
function generals:update(dt, beat) self.beat = beat end
function generals:draw()
    sky(0x8ea3b8)
    local frame = math.floor(self.beat) % 6
    local pop = math.min(1, self.beat)
    general("Ton", 66, 70 + (1 - pop) * 190 + math.sin(self.beat) * 5, frame, pop)
    local second = math.max(0, math.min(1, self.beat - 8))
    if second > 0 then general("Sam", 174, 70 + (1 - second) * 190 + math.sin(self.beat + 2) * 5, frame + 1, second) end
end

local river = scene({ captions = { { beat = 0, text = "Sông Thọ Xương" } } })
function river:start() self.beat = 0 end
function river:update(dt, beat, input)
    self.beat = beat
    if input.judgement == "perfect" then input.kick(0.4) end
end
function river:draw()
    sky(0xc9b8c4)
    Kit.set(0x8ea38a)
    love.graphics.rectangle("fill", 0, 40, 240, 40)
    Kit.set(0x5a6e89)
    love.graphics.rectangle("fill", 0, 70, 240, 90)
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 0, 138, 240, 102)
    -- The floating bridge, breaking in the middle
    for i = 0, 11 do
        local sag = (i > 3 and i < 8) and math.min(30, math.max(0, self.beat - 6) * 3) or 0
        Kit.set(0x000000)
        love.graphics.rectangle("fill", i * 20 + 1, 100 + sag, 18, 10)
        Kit.set(0xb57c5e)
        love.graphics.rectangle("fill", i * 20 + 2, 101 + sag, 16, 8)
    end
    for i = 0, 5 do
        man((i * 34 + self.beat * 9) % 130 - 10, 90 + i % 2 * 4, 0x5a6e89)
        man(250 - (i * 30 + self.beat * 12) % 140, 148 - i % 2 * 5, 0x9d4e3d)
    end
    if self.beat % 4 < 0.5 then
        Kit.set(0xfdf197)
        love.graphics.circle("fill", 60 + (math.floor(self.beat / 4) * 83) % 130, 105, 14 * (1 - self.beat % 4))
    end
end

local map = scene({})
function map:start() self.beat = 0 end
function map:update(dt, beat) self.beat = beat end
function map:draw()
    sky(0x5a6e89)
    Kit.set(0xd3b988)
    love.graphics.polygon("fill", 20, 30, 90, 12, 140, 36, 210, 24, 224, 60, 160, 90, 132, 130, 138, 160, 96, 160, 100, 118, 66, 90, 30, 74)
    local squeeze = math.min(1, self.beat / 14)
    dragon(108, 72, 11 - squeeze * 3, 0x4b7a5f, self.beat * 2, 0.4)
    dragon(108, 72, 60 - squeeze * 30, 0x9d4e3d, -self.beat, 0.33)
end

local stopped = scene({ captions = { { beat = 4, text = "Mười vạn quân do ngài Quang Bình … ngăn đoàn quân tiến" } } })
function stopped:start() self.beat = 0 end
function stopped:update(dt, beat) self.beat = beat end
function stopped:draw()
    sky(0xc9b8c4)
    Kit.set(0x655545)
    love.graphics.polygon("fill", 120, 140, 180, 30, 260, 140)
    Kit.set(0x314840)
    love.graphics.polygon("fill", 150, 140, 200, 70, 250, 140)
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 0, 140, 240, 100)
    local reach = math.min(120, self.beat * 16)
    for i = 0, 6 do
        local x = reach - i * 17
        if x > -10 then man(x, 128 + math.floor(self.beat * 2 + i) % 2 * 2 * (reach < 120 and 1 or 0), 0x5a6e89) end
    end
    if self.beat > 8 then
        Kit.set(0xd9452a)
        love.graphics.setLineWidth(6)
        love.graphics.line(160, 50, 200, 100)
        love.graphics.line(200, 50, 160, 100)
        love.graphics.setLineWidth(1)
    end
end

local march = scene({ captions = { { beat = 8, text = "Tam Điệp" } } })
function march:start() self.beat = 0 end
function march:update(dt, beat) self.beat = beat end
function march:draw()
    sky(0x1f2a44)
    Kit.set(0xfdf6e3)
    love.graphics.circle("fill", 200, 34, 12)
    Kit.set(0x314840)
    for i = 0, 5 do love.graphics.ellipse("fill", (i * 62 - self.beat * 6) % 330 - 40, 110, 46, 34) end
    Kit.set(0x655545)
    love.graphics.rectangle("fill", 0, 110, 240, 130)
    -- Pairs carry a third, asleep in a hammock, and take turns
    for i = 0, 2 do
        local x = (i * 90 + self.beat * 14) % 270 - 20
        local step = math.floor(self.beat * 2) % 2 * 2
        man(x, 134 + step, 0x9d4e3d)
        man(x + 36, 136 - step, 0x9d4e3d)
        Kit.set(0x000000)
        love.graphics.line(x, 126, x + 36, 126)
        man(x + 18, 134, 0x655545, true)
    end
    if self.beat > 8 then
        man(196, 80, 0xf0c656)
        Kit.text("Quang Trung", 196, 92, { size = 9, width = 80, color = { 1, 1, 1, 1 } })
    end
end

local wait = scene({ captions = { { beat = 0, text = "Đợi mùng năm" } } })
function wait:start() self.beat = 0 end
function wait:update(dt, beat) self.beat = beat end
function wait:draw()
    sky(0x9d4e3d)
    local day = math.min(5, 1 + math.floor(self.beat / 3))
    local tear = day < 5 and math.max(0, (self.beat % 3) - 2) or 0
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 69, 29, 102, 122)
    Kit.set(0xfdf6e3)
    love.graphics.rectangle("fill", 70, 30, 100, 120)
    Kit.text("Mùng " .. math.min(5, day + 1), 120, 70, { size = 24, width = 100 })
    love.graphics.push()
    love.graphics.translate(120 + tear * 140, 30 + tear * tear * 60)
    love.graphics.rotate(tear * 1.4)
    Kit.set(0xcdc6b9)
    love.graphics.rectangle("fill", -50, 0, 100, 120)
    Kit.text("Tết", 0, 12, { size = 10, width = 90 })
    Kit.text("Mùng " .. day, 0, 40, { size = 24, width = 100 })
    love.graphics.pop()
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 70, 26, 100, 8)
end

local charge = scene({ crank = true, beats = 16 })
function charge:start() self.travel, self.speed, self.broken, self.beat = 0, 0, {}, 0 end
function charge:update(dt, beat, input)
    self.beat = beat
    self.speed = math.max(0, self.speed - 60 * dt) + math.abs(input.turn) * 45
    self.speed = math.min(self.speed, 160)
    self.travel = self.travel + self.speed * dt
    local wall = math.floor(self.travel / 90)
    if wall >= 1 and not self.broken[wall] then
        self.broken[wall] = beat
        input.kick(1)
        Sfx.play("boom")
    end
end
function charge:result() return math.min(1, self.travel / 720) end
function charge:draw()
    sky(0x3b302e)
    -- Bronze drum: a star in rings, turning with the charge
    Kit.set(0x8a6f30, 0.8)
    for ring = 1, 6 do love.graphics.circle("line", 120, 80, ring * 22) end
    for i = 0, 11 do
        local a = i * math.pi / 6 + self.travel / 80
        love.graphics.line(120 + math.cos(a - 0.12) * 22, 80 + math.sin(a - 0.12) * 22, 120 + math.cos(a) * 66,
            80 + math.sin(a) * 66, 120 + math.cos(a + 0.12) * 22, 80 + math.sin(a + 0.12) * 22)
    end
    Kit.set(0x655545)
    love.graphics.rectangle("fill", 0, 140, 240, 100)
    local next = 90 - self.travel % 90
    Kit.set(0xb57c5e)
    for i = 0, 5 do love.graphics.rectangle("fill", 90 + next, 90 + i * 9, 10, 7) end
    local image = Kit.image("Resources/Images/shared/WarElephant.png")
    local quad = love.graphics.newQuad(math.floor(self.travel / 10) % 4 * 52, 0, 52, 40, image:getDimensions())
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, quad, 70, 140, 0, 2, 2, 26, 38)
    Kit.text("CRANK!", 120, 12, { size = 16, color = { 1, 1, 1, 1 } })
end

local toy = scene({ crank = true, beats = 16 })
function toy:start() self.squeeze, self.popped = 0, nil end
function toy:update(dt, beat, input)
    self.beat = beat
    if not self.popped then
        self.squeeze = math.min(1, self.squeeze + math.abs(input.turn) / (6 * math.pi))
        if self.squeeze >= 1 then
            self.popped = beat
            input.kick(1)
            Sfx.play("thud")
        end
    end
end
function toy:result() return self.squeeze end
function toy:draw()
    sky(0x4b7a5f)
    local flown = self.popped and (self.beat - self.popped) or 0
    local qing = self.squeeze > 0.45
    if qing then
        sprite("SamBody", 2, 1, 120, 112, 0.9)
    else
        -- Zhuang dress: dark indigo with a plain sash
        Kit.set(0x000000)
        love.graphics.polygon("fill", 92, 84, 148, 84, 164, 144, 76, 144)
        Kit.set(0x1f2a44)
        love.graphics.polygon("fill", 94, 86, 146, 86, 161, 142, 79, 142)
        Kit.set(0x9d4e3d)
        love.graphics.rectangle("fill", 88, 112, 64, 6)
    end
    local hx, hy = 120 + flown * 50, 62 - flown * 60 + flown * flown * 25
    sprite("SamHead", 3, self.popped and 1 or 0, hx, hy, 0.9 + self.squeeze * 0.15)
    if qing then sprite("SamHat", 1, 0, hx, hy - 28, 0.9) end
    -- The knot at his neck
    local width = 34 - self.squeeze * 24
    Kit.set(0x000000)
    love.graphics.ellipse("fill", 120, 92, width + 1, 7)
    Kit.set(0xf0c656)
    love.graphics.ellipse("fill", 120, 92, width, 6)
    if not self.popped then Kit.text("CRANK to squeeze!", 120, 8, { size = 12, color = { 1, 1, 1, 1 } }) end
end

local mound = scene({})
function mound:start() self.beat, self.landed = 0, 0 end
function mound:update(dt, beat, input)
    self.beat = beat
    local landed = math.min(14, math.floor(beat))
    if landed > self.landed then
        self.landed = landed
        input.kick(0.3)
    end
end
function mound:draw()
    sky(0xc9b8c4)
    Kit.set(0x655545)
    local height = math.min(1, self.beat / 12)
    love.graphics.ellipse("fill", 120, 150, 40 + height * 70, 10 + height * 55)
    Kit.set(0xb9a57c)
    love.graphics.rectangle("fill", 0, 150, 240, 90)
    for i = 1, math.min(14, math.ceil(self.beat)) do
        local fallen = math.min(1, self.beat - (i - 1))
        man(40 + (i * 53) % 160, -20 + fallen * (165 - (i % 4) * 9), 0x5a6e89, true)
    end
    if self.beat > 14 then
        love.graphics.push()
        love.graphics.translate(120, 55)
        love.graphics.rotate(-0.08)
        local slap = math.max(1, 2.5 - (self.beat - 14) * 3)
        love.graphics.scale(slap)
        Kit.set(0x000000)
        love.graphics.rectangle("fill", -66, -15, 132, 30)
        Kit.set(0xfdf6e3)
        love.graphics.rectangle("fill", -64, -13, 128, 26)
        Kit.text(MOUND_LABEL, 0, -11, { size = 14, width = 124 })
        love.graphics.pop()
    end
end

return { gongs, generals, river, map, stopped, march, wait, charge, toy, mound }
