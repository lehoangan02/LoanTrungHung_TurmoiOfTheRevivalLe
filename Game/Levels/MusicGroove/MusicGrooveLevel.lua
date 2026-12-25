-- The rhythm level, after Otto's Galactic Groove. Notes come along a lane; the crank moves the cursor
-- to their height and any button hits them. Long notes are held while the crank follows their bend.
-- Two scenes are pure cranking. Hit half to win.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")
local Song = require("Game.Levels.MusicGroove.Song")
local Scenes = require("Game.Levels.MusicGroove.Scenes.List")

local Level = Kit.new(LevelEnum.MusicGroove, "Thăng Long, Tết 1789",
    "Crank the cursor to each note and press F. Hold the long ones and follow them.")

local LANE_TOP, LANE_HEIGHT = 164, 36
local HIT_X = 40
local PIXELS_PER_BEAT = 44
local WINDOW, PERFECT = 0.35, 0.15 -- beats either side of the note
local NEAR = 0.22                  -- how close the cursor must be, in lane heights
Level.PASS = 0.5

-- One pattern for each scene: { beat, height, held beats, height at the end }
local PATTERNS = {
    { { 8, 0.5 }, { 10, 0.5 }, { 12, 0.5 }, { 14, 0.5 } },
    { { 2, 0.5 }, { 4, 0 }, { 6, 0.5 }, { 8, 1 }, { 10, 0.5 }, { 12, 0 }, { 14, 0.5 } },
    { { 1, 0 }, { 3, 0.5 }, { 5, 1 }, { 7, 0.5 }, { 8, 0.5 }, { 10, 0 }, { 12, 0.5 }, { 13, 0.5 }, { 14, 1 } },
    { { 1, 0.5 }, { 3, 0, 3, 0.5 }, { 9, 0.5, 3, 1 }, { 14, 0.5 } },
    { { 2, 0.5 }, { 4, 0.5 }, { 6, 1 }, { 8, 1 }, { 10, 0.5 }, { 12, 0 }, { 14, 0.5 } },
    { { 1, 0.5 }, { 3, 1 }, { 5, 0.5 }, { 7, 0 }, { 9, 0.5 }, { 11, 1 }, { 13, 0.5 }, { 15, 0 } },
    { { 2, 1 }, { 5, 0.5 }, { 8, 0 }, { 11, 0.5 }, { 14, 1 } },
    {}, -- cranking
    {}, -- cranking
    { { 2, 0.5 }, { 4, 0.5 }, { 6, 0 }, { 8, 1 }, { 10, 0, 4, 1 } },
}
local CRANK_WORTH = 6 -- a crank scene counts like this many notes

function Level:reset()
    for _, scene in ipairs(Scenes) do scene:load() end
    self.cursor = 0.5
    self.hits, self.total = 0, 0
    for i, pattern in ipairs(PATTERNS) do
        self.total = self.total + (Scenes[i].crank and CRANK_WORTH or #pattern)
    end
    self.buttonDown = true -- so a key still held from before counts for nothing
    self:startScene(1)
    self.clock = 0 -- beats since the song began
end

function Level:startScene(index)
    self.index = index
    self.scene = Scenes[index]
    self.beat = 0
    self.holding = nil
    self.judgement, self.judgedAt = nil, 0
    self.notes = {}
    for _, spec in ipairs(PATTERNS[index]) do
        table.insert(self.notes, { beat = spec[1], y = spec[2], hold = spec[3], to = spec[4] })
    end
    self.scene:start()
end

local function isButtonDown()
    return love.keyboard.isDown("f", "w", "s", "a", "d") or InputManager:isEventKY040ButtonPressed()
end

function Level:judge(word, points)
    self.judgement, self.judgedAt = word, self.beat
    self.thisFrame = word
    self.hits = self.hits + points
    if word ~= "miss" then Sfx.play(word == "perfect" and "drum" or "click") end
end

function Level:updateNotes(pressed, down)
    local held = self.holding
    if held then
        local done = (self.beat - held.beat) / held.hold
        if done >= 1 then
            self.holding = nil
            self:judge("perfect", 1)
        elseif not down or math.abs(self.cursor - (held.y + (held.to - held.y) * done)) > NEAR + 0.08 then
            self.holding = nil
            self:judge("miss", 0)
        end
        return
    end
    for i, note in ipairs(self.notes) do
        local off = self.beat - note.beat
        if off > WINDOW then
            table.remove(self.notes, i)
            self:judge("miss", 0)
            return
        elseif pressed and off >= -WINDOW and math.abs(self.cursor - note.y) <= NEAR then
            table.remove(self.notes, i)
            if note.hold then
                self.holding = note
            else
                self:judge(math.abs(off) <= PERFECT and "perfect" or "good", 1)
            end
            return
        end
    end
end

function Level:syncSong()
    local song = Song.source()
    local at = (self.clock * Song.BEAT) % (Song.BEATS * Song.BEAT)
    local starting = not song:isPlaying()
    if starting then song:play() end
    -- The music follows the game's clock, so a pause or a slow frame cannot pull them apart
    local drift = math.abs(song:tell() - at)
    if starting or (drift > 0.15 and drift < Song.BEATS * Song.BEAT - 0.15) then song:seek(at) end
end

function Level:step(dt)
    self.thisFrame = nil
    self.clock = self.clock + dt / Song.BEAT
    self.beat = self.beat + dt / Song.BEAT
    self:syncSong()

    local turn = InputManager.crankTurn
    self.cursor = math.max(0, math.min(1, self.cursor + turn / math.pi))

    local down = isButtonDown()
    local pressed = down and not self.buttonDown
    self.buttonDown = down
    if not self.scene.crank then self:updateNotes(pressed, down) end

    self.scene:update(dt, self.beat, {
        turn = turn,
        judgement = self.thisFrame,
        kick = function(strength)
            self:shake(strength * 3)
            local stick = love.joystick and love.joystick.getJoysticks()[1]
            if stick then stick:setVibration(strength, strength, 0.15) end
        end,
    })

    if self.beat >= self.scene.beats then
        if self.scene.crank then self.hits = self.hits + CRANK_WORTH * self.scene:result() end
        if self.index < #Scenes then
            self:startScene(self.index + 1)
        else
            Song.source():stop()
            local share = math.floor(100 * self.hits / self.total + 0.5)
            if share >= 100 * Level.PASS then
                self:win("Victory! " .. share .. "%")
            else
                self:lose("Off beat: " .. share .. "%")
            end
        end
    end
end

local function laneY(height)
    return LANE_TOP + 4 + (1 - height) * (LANE_HEIGHT - 8)
end

function Level:paint()
    self.scene:draw()

    Kit.set(0x000000, 0.8)
    love.graphics.rectangle("fill", 0, LANE_TOP - 4, 240, LANE_HEIGHT + 8)
    if not self.scene.crank then
        Kit.set(0xffffff, 0.5)
        love.graphics.line(HIT_X, LANE_TOP - 4, HIT_X, LANE_TOP + LANE_HEIGHT + 4)
        local function draw(note, held)
            local x = HIT_X + (note.beat - self.beat) * PIXELS_PER_BEAT
            if x > 250 then return end
            if note.hold then
                Kit.set(0xd98c46)
                love.graphics.setLineWidth(5)
                love.graphics.line(math.max(x, HIT_X), laneY(held and self.cursor or note.y),
                    x + note.hold * PIXELS_PER_BEAT, laneY(note.to))
                love.graphics.setLineWidth(1)
            end
            if not held then
                Kit.set(0xf0c656)
                love.graphics.circle("fill", x, laneY(note.y), 6)
            end
        end
        for _, note in ipairs(self.notes) do draw(note) end
        if self.holding then draw(self.holding, true) end
        Kit.set(self.holding and 0xfdf197 or 0xffffff)
        love.graphics.circle("line", HIT_X, laneY(self.cursor), 8)
        if self.judgement and self.beat - self.judgedAt < 1 then
            Kit.text(self.judgement, HIT_X + 2, LANE_TOP - 18, { size = 10, width = 60, color = { 1, 1, 1, 1 } })
        end
    else
        Kit.set(0xf0c656)
        love.graphics.rectangle("fill", 10, LANE_TOP + 12, 220 * self.scene:result(), 12)
        Kit.set(0xffffff)
        love.graphics.rectangle("line", 10, LANE_TOP + 12, 220, 12)
    end

    local caption
    for _, line in ipairs(self.scene.captions) do
        if self.beat >= line.beat then caption = line.text end
    end
    Kit.set(0x000000)
    love.graphics.rectangle("fill", 0, 204, 240, 36)
    if caption then Kit.text(caption, 120, 207, { size = 10, width = 224, color = { 1, 1, 1, 1 } }) end
end

function Level:unload()
    Song.source():stop()
end

return Level
