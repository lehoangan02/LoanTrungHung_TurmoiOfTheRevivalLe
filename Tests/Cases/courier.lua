local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("CourierRide")
    return Driver.level("CourierRide")
end

return {
    { "the crank steers", function()
        local level = open()
        Driver.hold("k")
        Driver.wait(0.3)
        assert(level.x > 130, "the horse did not turn")
    end },
    { "riding past a station's side of the road gives a fresh horse", function()
        local level = open()
        level.things = { { at = 100, x = 178, kind = "station" } }
        level.x, level.stamina = 178, 0.3
        Driver.waitUntil("the station", 3, function() return level.stamina > 0.9 end)
    end },
    { "a spent horse loses", function()
        local level = open()
        level.things, level.stamina = {}, 0.02
        Driver.waitUntil("the horse to fall", 3, function() return level.isLost end)
    end },
    { "obstacles cost hearts, and the end of the road wins", function()
        local level = open()
        level.things = { { at = 40, x = 120, kind = "rock" } }
        Driver.wait(1)
        assert(level.hearts == 2, "the rock did nothing")
        level.ridden = level.LENGTH - 10
        Driver.waitUntil("Phú Xuân", 3, function() return level.isWon end)
    end },
    { "a rider who steers to every station can finish", function()
        local level = open()
        -- No obstacles: only the horses matter here
        for i = #level.things, 1, -1 do
            if level.things[i].kind ~= "station" then table.remove(level.things, i) end
        end
        for _ = 1, 60 * 60 do
            for _, thing in ipairs(level.things) do
                if not thing.done and thing.at > level.ridden - 6 and thing.at < level.ridden + 200 then
                    level.x = thing.x
                end
            end
            Driver.step()
            if level.isWon or level.isLost then break end
        end
        assert(level.isWon, "the stations are too far apart: rode " .. math.floor(level.ridden))
    end },
}
