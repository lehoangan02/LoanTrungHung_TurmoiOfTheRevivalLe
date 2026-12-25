local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("Scouting")
    return Driver.level("Scouting")
end

local function lookAt(level, target, zoom)
    level.x, level.y, level.zoom = target.x, target.y, zoom
    Driver.tap("f")
end

return {
    { "a sketch counts only near the middle and at the right zoom", function()
        local level = open()
        local target = level.targets[1]
        lookAt(level, target, 1)
        assert(not target.done, "too far still counted")
        lookAt(level, target, 3)
        assert(not target.done, "too close still counted")
        lookAt(level, { x = target.x + 40, y = target.y }, 2)
        assert(not target.done, "off centre still counted")
        lookAt(level, target, 2)
        assert(target.done, "a good sketch did not count")
    end },
    { "the crank, tilt and zoom keys all move the spyglass", function()
        local level = open()
        local x, y = level.x, level.y
        Driver.hold("k")
        Driver.hold("s")
        Driver.hold("d")
        Driver.wait(0.5)
        assert(level.x > x and level.y > y and level.zoom > 1.3, "it did not move")
    end },
    { "the face distance sets the zoom when there is a sensor", function()
        local level = open()
        local Distance = require("Game.Input.Distance")
        local read = Distance.read
        Distance.read = function() return 150 end
        Driver.wait(1)
        Distance.read = read
        assert(level.zoom > 2.9, "leaning in did not zoom: " .. level.zoom)
    end },
    { "all five sketched wins, and running out of paper loses", function()
        local level = open()
        for _, target in ipairs(level.targets) do lookAt(level, target, 2) end
        assert(level.isWon, "no win")
        level = open()
        level.sketches = 1
        lookAt(level, { x = 450, y = 340 }, 2)
        assert(level.isLost, "no loss")
    end },
}
