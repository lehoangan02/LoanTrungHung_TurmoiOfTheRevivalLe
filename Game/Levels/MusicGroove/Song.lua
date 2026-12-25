-- The rhythm level's own music, made in code: a 16-beat loop on a five-note scale, with drum and gong.
local Song = {}

Song.BEAT = 0.5 -- seconds: 120 beats a minute
Song.BEATS = 16
local RATE = 22050

-- One note a beat, in Hz (D E G A B). 0 is a rest
local TUNE = { 294, 392, 440, 392, 494, 440, 392, 0, 330, 392, 440, 494, 587, 494, 440, 0 }

function Song.source()
    if Song.made then return Song.made end
    local perBeat = math.floor(Song.BEAT * RATE)
    local data = love.sound.newSoundData(perBeat * Song.BEATS, RATE, 16, 1)
    local random = love.math.newRandomGenerator(3)
    for beat = 0, Song.BEATS - 1 do
        local note = TUNE[beat + 1]
        for i = 0, perBeat - 1 do
            local t = i / RATE
            local sample = 0
            if note > 0 then -- a plucked string
                sample = 0.22 * (math.sin(2 * math.pi * note * t) + 0.4 * math.sin(4 * math.pi * note * t))
                    * math.exp(-5 * t)
            end
            local low = beat % 2 == 0 and 75 or 105 -- the drum
            sample = sample + 0.4 * math.sin(2 * math.pi * low * t) * math.exp(-18 * t)
                + 0.1 * (random:random() * 2 - 1) * math.exp(-60 * t)
            if beat % 8 == 0 then -- the gong
                sample = sample + 0.2 * (math.sin(2 * math.pi * 147 * t) + math.sin(2 * math.pi * 203 * t)) * math.exp(-4 * t)
            end
            data:setSample(beat * perBeat + i, math.max(-1, math.min(1, sample)))
        end
    end
    Song.made = love.audio.newSource(data, "static")
    Song.made:setLooping(true)
    return Song.made
end

return Song
