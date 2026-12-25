-- interface for the scenes of the rhythm level
-- The level plays the scenes in order and draws the note lane (y 164 to 200)
-- and the caption (y 204 to 236) on top of them.
local Scene = {}
Scene.__index = Scene

-- How long the scene lasts, in multiples of 8 beats
Scene.beats = 16
-- Words under the lane, only ones written on the board: { beat = 0, text = "..." }
Scene.captions = {}
-- true when the player cranks in this scene instead of hitting notes
Scene.crank = false

-- Once, when the level loads: images and sounds
function Scene:load()
end

-- Every time the scene begins, retries included: put everything back to the start
function Scene:start()
end

-- beat: beats since the scene began, with fractions, taken from the position in the music
-- input.turn: radians the crank turned this frame, clockwise positive
-- input.judgement: "perfect", "good", "miss" or nil, for a note judged this frame
-- input.kick(strength): shakes the screen and vibrates a gamepad, strength 0 to 1
function Scene:update(dt, beat, input)
end

-- In 240x240 coordinates, already scaled. Fills the whole screen.
function Scene:draw()
end

-- Crank scenes only: how well the player did, 0 to 1
function Scene:result()
    return 1
end

function Scene:unload()
end

return Scene
