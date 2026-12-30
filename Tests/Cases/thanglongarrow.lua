-- The arrow to the nearest man: it never blinks or jumps, and stays while nobody is in view
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")

local STEP = 1 / 60

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1e6
    level.enemies, level.shots, level.pots = {}, {}, {}
    return level
end

-- A man who stays where he is put
local function man(level, dx, dy)
    return { x = level.x + dx, y = level.y + dy, kind = "spear", stunned = 1e6 }
end

-- Run `frames`, checking after each that strength and direction moved no more than allowed. each: called before a step.
local function watch(level, frames, each)
    local arrow = level.ARROW
    for frame = 1, frames do
        local strength, angle = level.guide.strength, level.guide.angle
        if each then each(frame) end
        Driver.step()
        local now = level.guide.strength
        assert(math.abs(now - strength) <= STEP / arrow.fade + 1e-9, "strength jumped from " .. strength .. " to " .. now)
        if strength > 0 and now > 0 then
            local off = (level.guide.angle - angle + math.pi) % (2 * math.pi) - math.pi
            assert(math.abs(off) <= arrow.turn * STEP + 1e-9, "the arrow swung " .. off .. " in one frame")
        end
    end
end

return {
    { "it starts hidden, waits, fades in and then stays at full strength for seconds", function()
        local level = open()
        level.enemies = { man(level, 600, 0) }
        level:freshArrow()
        watch(level, 20)
        assert(level.guide.strength == 0, "shown at once")
        watch(level, 60)
        assert(level.guide.strength == 1, "not full: " .. level.guide.strength)
        watch(level, 300, function() assert(level.guide.strength == 1, "it blinked") end)
    end },
    { "a man at the very edge of the screen does not switch it on and off", function()
        local level = open()
        local one = man(level, 600, 0)
        level.enemies = { one }
        level:freshArrow()
        watch(level, 90)
        local edge = level.camera.x + 240
        local changes, last, falling = 0, 0, nil
        watch(level, 240, function(frame)
            one.x = edge + (frame % 8 < 4 and -3 or 3) -- in and out, a few pixels
            local down = level.guide.strength < last
            if level.guide.strength ~= last then
                if falling ~= nil and down ~= falling then changes = changes + 1 end
                falling = down
            end
            last = level.guide.strength
        end)
        assert(changes <= 1 and level.guide.strength == 0, changes .. " changes of mind, " .. level.guide.strength)
    end },
    { "a new target is turned to, not jumped to, and two about as near do not take turns", function()
        local level = open()
        local east, west = man(level, 600, 0), man(level, -590, 0)
        level.enemies = { east }
        level:freshArrow()
        watch(level, 90)
        level.enemies = { east, west }
        watch(level, 120, function(frame) west.x = level.x - 600 + (frame % 2 == 0 and 20 or -20) end)
        assert(level.guide.target == east, "it swapped targets")
        level.enemies = { west }
        watch(level, 120)
        assert(math.abs(math.abs(level.guide.angle) - math.pi) < 0.3, "not pointing west: " .. level.guide.angle)
        -- Fading out, it keeps pointing the same way
        local angle = level.guide.angle
        level.enemies = { man(level, 0, -20), west }
        watch(level, 60)
        assert(level.guide.strength == 0 and level.guide.angle == angle, "it turned while fading out")
    end },
    { "over a ride with men crossing the edge of the screen it never pops or jumps", function()
        local level = open()
        for i = 1, 6 do level.enemies[i] = man(level, 0, 0) end
        local x, y = level.x, level.y
        local shown = 0
        Driver.hold("f")
        Driver.hold("k")
        watch(level, 900, function(frame)
            for i, one in ipairs(level.enemies) do
                local a = frame * STEP * (0.3 + i * 0.07) + i
                local r = 130 + 70 * math.sin(frame * STEP * (1 + i * 0.3))
                one.x, one.y = x + math.cos(a) * r, y + math.sin(a) * r
            end
            if frame % 300 > 200 then
                for _, one in ipairs(level.enemies) do one.x = one.x + 500 end
            end
            if level.guide.strength > 0 then shown = shown + 1 end
        end)
        Driver.release("k")
        Driver.release("f")
        assert(shown > 100, "it hardly showed: " .. shown)
    end },
    { "the arrow to the river is steady too, and pausing freezes a fade", function()
        local level = open()
        level:startAt(29.5, 4.1)
        level.enemies = {}
        Driver.wait(2)
        assert(level.open and not level:onScreen(Map.exit[1], Map.exit[2]), "nothing to point at")
        assert(level.guide.target == level.guide.exit and level.guide.strength == 1, "no arrow to the river")
        watch(level, 240, function() assert(level.guide.strength == 1, "it blinked") end)
        level:freshArrow()
        Driver.wait(0.8)
        local strength = level.guide.strength
        assert(strength > 0 and strength < 1, "not half faded in: " .. strength)
        Driver.tap("p")
        strength = level.guide.strength
        Driver.wait(1)
        assert(level.guide.strength == strength, "it went on fading while paused")
    end },
}
