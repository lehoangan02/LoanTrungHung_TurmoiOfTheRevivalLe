-- The fort at the end of Thăng Long: its gates, the captain and the restart points
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")

local function open()
    Driver.openLevel("ThangLong")
    return Driver.level("ThangLong")
end

local function captainOf(level)
    for _, enemy in ipairs(level.enemies) do
        if enemy.kind == "captain" then return enemy end
    end
end

-- Inside the shut fort, with nobody but the captain, who does not fight unless told to
local function alone()
    local level = open()
    level.safeFor = 1000
    level.x, level.y = Map.at(27.6, 4.1)
    level:follow(1)
    Driver.waitUntil("the gate to shut", 1, function() return level.shut end)
    local captain = captainOf(level)
    captain.reload, captain.pause = 1000, 1000
    level.enemies, level.shots, level.pots = { captain }, {}, {}
    return level, captain
end

local function sets(level)
    local count = 0
    for _, thing in ipairs(level.breakables) do
        if (thing.kind == "kegs" or thing.kind == "pots") and thing.x > Map.doors.west.x then count = count + 1 end
    end
    return count
end

local function near(level, x, y)
    local best, far
    for _, thing in ipairs(level.breakables) do
        if thing.kind == "kegs" or thing.kind == "pots" then
            local d = (thing.x + 13 - x) ^ 2 + (thing.y + 13 - y) ^ 2
            if not far or d < far then best, far = thing, d end
        end
    end
    return best
end

local function lose(level)
    for _ = 1, 3 do
        level.safeFor = 0
        level:hurt("Test")
    end
    assert(level.isLost, "still alive")
    Driver.wait(2)
    Driver.confirm()
    Driver.waitUntil("a new try", 5, function() return level.hearts == 3 and not level.isLost end)
    Driver.wait(1)
end

return {
    { "the west gate shuts behind the horse, and men left outside run off", function()
        local level = open()
        level.safeFor = 1000
        assert(Map.canRide(Map.doors.west.x + 6, level.y, level.breakables), "shut from the start")
        level.x, level.y = Map.at(27.6, 4.1)
        level:follow(1)
        local x, y = Map.at(25.6, 4.1)
        local late = { x = x + 8, y = y, group = 6 }
        table.insert(level.enemies, late)
        Driver.wait(0.5)
        assert(level.shut, "the gate is open")
        assert(not Map.canRide(Map.doors.west.x + 6, level.y, level.breakables), "rode out through the gate")
        Driver.wait(4)
        for _, enemy in ipairs(level.enemies) do
            assert(enemy.x > Map.doors.west.x, "someone is still outside")
            assert(enemy.group == 7, "a man of group " .. tostring(enemy.group) .. " is inside")
        end
        assert(level:left() == 7, level:left() .. " in the courtyard") -- five on foot, a horseman and the captain
    end },
    { "shots and laps do not break the gates", function()
        local level = alone()
        local doors = Map.doors
        level.shots = { { x = doors.west.x + 30, y = level.y, vx = -65, vy = 0 } }
        level.x, level.y, level.aim = doors.west.x + 30, level.y, math.pi
        level:strike()
        Driver.wait(1)
        assert(#level.shots == 0, "the shot flew through")
        assert(not Map.canRide(doors.west.x + 6, level.y, level.breakables), "the west gate broke")
        assert(not Map.canRide(doors.east.x + 6, level.y, level.breakables), "the east gate broke")
    end },
    { "the captain's armor turns the blade, two blasts or clouds break it, and then a lap kills him", function()
        for _, kinds in ipairs({ { "kegs", "kegs" }, { "pots", "kegs" } }) do
            local level, captain = alone()
            captain.x, captain.y = Map.at(30.9, 4.1) -- away from the courtyard's own kegs and pots
            local function lap()
                level.x, level.y, level.aim = captain.x - level.RADIUS, captain.y, 0
                level:strike()
            end
            lap()
            assert(level.killed == 0 and captain.armor == 2, "the blade got through")
            for i, kind in ipairs(kinds) do
                local thing = { kind = kind, x = captain.x + 5, y = captain.y - 13, w = 26, h = 26 }
                table.insert(level.breakables, thing)
                level:smash(thing)
                Driver.wait(0.3)
                assert(captain.armor == 2 - i, "armor " .. captain.armor .. " after " .. i)
                assert(captain.stunned > 0, "he was not shaken")
                Driver.wait(5) -- one cloud breaks no more than one plate
                assert(captain.armor == 2 - i, "one " .. kind .. " broke two plates")
            end
            level.strikes = {}
            lap()
            assert(level.killed == 1, "he lived")
        end
    end },
    { "his beat takes him within reach of every set of kegs and pots", function()
        local level, captain = alone()
        level.x, level.y = Map.at(27.6, 6.5) -- out of his way
        captain.pause = 0
        local reached = {}
        for _ = 1, 60 * 45 do
            Driver.step()
            for _, thing in ipairs(level.breakables) do
                local reach = thing.kind == "kegs" and level.BLAST or thing.kind == "pots" and level.CLOUD or 0
                if (thing.x + 13 - captain.x) ^ 2 + (thing.y + 13 - captain.y) ^ 2 < reach ^ 2 then reached[thing] = true end
            end
        end
        local count = 0
        for _ in pairs(reached) do count = count + 1 end
        assert(count == 4, "he came near " .. count)
    end },
    { "used kegs and pots are replaced while he has armor, and not after", function()
        local level, captain = alone()
        captain.x, captain.y = Map.at(30.9, 4.1)
        assert(sets(level) == 4, sets(level) .. " sets")
        for _ = 1, 4 do level:smash(near(level, captain.x, captain.y)) end
        Driver.wait(1)
        assert(sets(level) == 0 and captain.armor == 2, "he was too close for this test")
        Driver.waitUntil("fresh ones", 10, function() return sets(level) == 4 end)
        captain.armor = 0
        for _ = 1, 4 do level:smash(near(level, captain.x, captain.y)) end
        captain.x = captain.x + 1
        Driver.wait(10)
        assert(sets(level) == 0, "replaced for nothing")
    end },
    { "he takes aim, then fires a wide spread that wounds, and stepping aside avoids it", function()
        for _, aside in ipairs({ false, true }) do
            local level, captain = alone()
            level.x, level.y = Map.at(29.9, 4.1)
            level:follow(1)
            captain.x, captain.y, captain.heading, captain.reload = level.x + 90, level.y, math.pi, 0
            level.safeFor = 0
            Driver.waitUntil("him to aim", 1, function() return captain.aiming end)
            if aside then level.y = level.y - 75 end
            Driver.waitUntil("the shot", 2, function() return #level.shots > 0 end)
            assert(#level.shots == 5, #level.shots .. " pellets")
            captain.reload = 1000
            Driver.wait(3)
            assert(level.hearts == (aside and 3 or 2), level.hearts .. " hearts")
        end
    end },
    { "his own shot sets off the kegs beside him", function()
        local level, captain = alone()
        local x, y = Map.at(29.3, 5.1)
        captain.x, captain.y, captain.heading, captain.reload = x + 24, y, math.pi, 0
        level.x, level.y = x - 70, y
        level:follow(1)
        Driver.waitUntil("his armor to crack", 4, function() return captain.armor == 1 end)
    end },
    { "no more than two gunners aim at once", function()
        local level = alone()
        for i = 1, 5 do
            local x, y = Map.at(29.6, 4.5 - 0.2 * i)
            table.insert(level.enemies, { x = x, y = y, group = 7, kind = "gun", reload = 0 })
        end
        local most = 0
        for _ = 1, 300 do
            Driver.step()
            most = math.max(most, level:gunsAiming())
        end
        assert(most == 2, most .. " at once")
    end },
    { "when the last man falls the east gate opens, and riding out to the river wins", function()
        local level, captain = alone()
        local gate = Map.doors.east
        assert(not Map.canRide(gate.x + 6, captain.y, level.breakables), "open too early")
        captain.armor = 0
        level.x, level.y, level.aim = captain.x - level.RADIUS, captain.y, 0
        level:strike()
        Driver.wait(2)
        assert(level.open and not level.isWon, "the gate is shut, or it is over too soon")
        assert(Map.canRide(gate.x + 6, Map.exit[2], level.breakables), "the gate blocks the way")
        level.x, level.y = Map.exit[1] - 20, Map.exit[2]
        Driver.waitUntil("the win", 1, function() return level.isWon end)
        Driver.wait(2.5)
        Driver.confirm()
        Driver.waitForLevel("HaTienStory")
    end },
    { "Retry starts from the gate, then the stone road, then the fort", function()
        local level = open()
        lose(level)
        assert(level.x < Map.at(2, 0), "not back at the gate")
        level.safeFor = 1000
        level.x, level.y = Map.at(14.5, 4.6)
        Driver.wait(0.2)
        lose(level)
        assert(math.abs(level.x - Map.at(14.5, 0)) < 2, "not on the stone road")
        for _, enemy in ipairs(level.enemies) do assert(enemy.group >= 5, "group " .. enemy.group .. " is back") end
        level.safeFor = 1000
        level.x, level.y = Map.at(27.6, 4.1)
        Driver.wait(0.5)
        lose(level)
        assert(level.shut and level.x > Map.doors.west.x, "not in the fort")
        assert(level:left() == 7 and captainOf(level).armor == 2, "the wrong men")
        Driver.openLevel("ThangLong")
        assert(level.x < Map.at(2, 0) and not level.shut, "opening the level afresh kept the restart point")
    end },
}
