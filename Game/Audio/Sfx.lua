-- Short sounds made in code, so the game needs no sound files. Sfx.play("thud")
local Sfx = {}

local RATE = 22050

-- length in seconds, pitch in Hz at the start and end, noise from 0 (pure tone) to 1
local sounds = {
    thud  = { 0.09, 180, 60, 0.3, 0.5 },
    clang = { 0.22, 1250, 1180, 0.08, 0.45 }, -- a plate of armor taking a hit
    boom  = { 0.5, 120, 30, 0.8, 0.8 },
    star  = { 0.18, 660, 1320, 0.0, 0.35 },
    gong  = { 1.2, 196, 185, 0.02, 0.5 },
    drum  = { 0.25, 110, 55, 0.15, 0.8 },
    click = { 0.04, 900, 700, 0.1, 0.3 },
    step  = { 0.05, 140, 100, 0.6, 0.2 },
    slash = { 0.2, 1400, 260, 0.85, 0.45 },
    crack = { 0.22, 900, 300, 0.7, 0.4 },
    roar  = { 0.8, 420, 260, 0.35, 0.6 },
    splash = { 0.3, 300, 80, 0.95, 0.4 },
}

local sources = {}

local function make(spec)
    local length, from, to, noise, volume = unpack(spec)
    local count = math.floor(length * RATE)
    local data = love.sound.newSoundData(count, RATE, 16, 1)
    local random = love.math.newRandomGenerator(7)
    local phase = 0
    for i = 0, count - 1 do
        local t = i / count
        phase = phase + (from + (to - from) * t) / RATE
        local tone = math.sin(phase * 2 * math.pi) + 0.3 * math.sin(phase * 2 * math.pi * 2.76)
        local sample = tone * (1 - noise) + (random:random() * 2 - 1) * noise
        data:setSample(i, math.max(-1, math.min(1, sample * (1 - t) ^ 2 * volume)))
    end
    return love.audio.newSource(data, "static")
end

function Sfx.play(name)
    if not love.audio then return end
    if not sources[name] then
        sources[name] = make(assert(sounds[name], "no sound called " .. name))
    end
    local source = sources[name]
    source:stop()
    source:play()
end

return Sfx
