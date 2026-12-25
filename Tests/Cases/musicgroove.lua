local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("MusicGroove")
    return Driver.level("MusicGroove")
end

-- Play as a perfect player would: move to each note, press on the beat, hold the long ones
local function play(level, seconds)
    local InputManager = require("Game.Input.InputManager")
    for _ = 1, math.ceil(seconds * 60) do
        local note = level.holding or level.notes[1]
        Driver.release("f")
        if level.scene.crank then
            Driver.hold("k")
        else
            Driver.release("k")
            if note then
                if level.holding then
                    Driver.hold("f")
                    level.cursor = note.y + (note.to - note.y) * (level.beat - note.beat) / note.hold
                elseif math.abs(level.beat - note.beat) < 0.1 then
                    level.cursor = note.y
                    Driver.hold("f")
                end
            end
        end
        Driver.step()
        if level.isWon or level.isLost then break end
    end
end

return {
    { "a press on the beat at the right height is a hit, elsewhere it is not", function()
        local level = open()
        level:startScene(2)
        level.cursor = 0
        level.beat = 2
        Driver.tap("f")
        assert(level.hits == 0, "hit from the wrong height")
        level:startScene(2)
        level.cursor = 0.5
        level.beat = 1.95
        Driver.tap("f")
        assert(level.hits == 1, "no hit on the beat")
    end },
    { "the crank moves the cursor", function()
        local level = open()
        Driver.hold("k")
        Driver.wait(0.5)
        assert(level.cursor > 0.65, "the cursor stayed at " .. level.cursor)
    end },
    { "playing every note through all ten scenes wins", function()
        local level = open()
        play(level, 90)
        assert(level.isWon, "not won: " .. level.hits .. " of " .. level.total .. " in scene " .. level.index)
        assert(level.hits > level.total * 0.9, "missed notes: " .. level.hits .. " of " .. level.total)
    end },
    { "doing nothing loses", function()
        local level = open()
        Driver.waitUntil("the end of the song", 90, function() return level.isLost end)
    end },
}
