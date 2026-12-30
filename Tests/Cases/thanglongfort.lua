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
    Driver.waitUntil("the gate to shut", 4, function() return level.shut end)
    local captain = captainOf(level)
    captain.reload, captain.pause = 1000, 1000
    captain.awake = true -- as if the horse had already come near his post
    level.enemies, level.shots, level.pots = { captain }, {}, {}
    return level, captain
end

-- How many sets of kegs and pots still stand in the courtyard
local function sets(level)
    local seen, count = {}, 0
    for _, thing in ipairs(level.breakables) do
        if thing.set and thing.x > Map.doors.west.x and not seen[thing.set] then
            seen[thing.set], count = true, count + 1
        end
    end
    return count
end

local function near(level, x, y)
    local best, far
    for _, thing in ipairs(level.breakables) do
        if thing.kind == "kegs" or thing.kind == "pots" then
            local d = (thing.x + 6 - x) ^ 2 + (thing.y + 6 - y) ^ 2
            if not far or d < far then best, far = thing, d end
        end
    end
    return best
end

-- Break the whole set nearest a point, as shots would, and let it finish
local function useUp(level, x, y)
    level:setOff(near(level, x, y))
    Driver.wait(2)
end

local function lose(level)
    for _ = 1, Driver.life(level) do
        level.safeFor = 0
        level:hurt("Test")
    end
    assert(level.isLost, "still alive")
    Driver.wait(2)
    Driver.confirm()
    Driver.waitUntil("a new try", 5, function() return Driver.life(level) == 6 and not level.isLost end)
    Driver.wait(1)
end

return {
    { "the west gate shuts behind the horse at once, and stops him but not the men behind", function()
        local level = open()
        level.safeFor = 1000
        assert(Map.canRide(Map.doors.west.x + 6, level.y, level.breakables), "shut from the start")
        level.x, level.y = Map.at(27.6, 4.1)
        level:follow(1)
        Driver.step()
        assert(level.shut, "it did not shut at once")
        assert(not Map.canRide(Map.doors.west.x + 6, level.y, level.breakables), "rode out through the gate")
        assert(level:left() == 60, level:left() .. " left")
    end },
    { "all sixty skipped come in, four at a time, none go back out, and every one can be reached", function()
        local level = open()
        assert(level:left() == 60)
        level.safeFor = 1000
        level.x, level.y = Map.at(27.6, 4.1)
        level:follow(1)
        Driver.step()
        local west = Map.sections[6].west
        local inside = {}
        local function check()
            local guests = 0
            for _, man in ipairs(level.enemies) do
                if man.x > west then
                    inside[man] = true
                    if man.admitted then guests = guests + 1 end
                    assert(man.admitted or man.section == 6, "walked in without being let in")
                else
                    assert(not inside[man], "a " .. man.kind .. " went back out")
                end
            end
            assert(guests <= 4, guests .. " followers inside")
            return guests
        end
        Driver.waitUntil("four of them inside", 120, function() return check() == 4 end)
        for _ = 1, 600 do
            Driver.step()
            check()
        end
        local arrowless = 0
        for _, man in ipairs(level.enemies) do if level:shutOut(man) then arrowless = arrowless + 1 end end
        assert(arrowless > 10, "nobody waits outside")
        -- Kill whoever is inside, again and again, until the last has been let in
        local frames = 0
        Driver.waitUntil("all of them to fall", 400, function()
            check()
            frames = frames + 1
            for i = #level.enemies, 1, -1 do
                local man = level.enemies[i]
                if man.x > west and frames % 120 == 0 then
                    -- On ground the horse can bring its ring over
                    assert(Map.dry(man.x, man.y, Map.EDGE) and man.x < Map.doors.east.x, "out of reach at " .. man.x)
                    table.remove(level.enemies, i)
                end
            end
            assert(#level.enemies == 0 or not level.open, "the east gate opened with men still waiting")
            return #level.enemies == 0
        end)
        io.stdout:write(string.format("      the last of them fell after %.0f s of fighting\n", frames / 60))
        Driver.step()
        assert(level.open, "the east gate stayed shut")
    end },
    { "a man on the wrong side of a section walks in, and does not go back out", function()
        for _, number in ipairs({ 3, 6 }) do
            local level = open()
            level.safeFor = 1000
            local section = Map.sections[number]
            level:startAt(number == 3 and 12.6 or 27.6, 4.1)
            Driver.step()
            local x, y = section.west - 40, section.entry[2]
            local man = { x = x, y = y, section = number, kind = "spear", post = { x, y }, reload = 1000, stunned = 0 }
            level.enemies = { man }
            Driver.waitUntil("him to walk in", 20, function() return man.x > section.west + 16 end)
            for _ = 1, 600 do
                Driver.step()
                assert(man.x > section.west, "back out of section " .. number)
            end
        end
    end },
    { "a charge stops short of the start of its section", function()
        local level = open()
        level.safeFor = 1000
        level:startAt(12.6, 4.1)
        local west = Map.sections[3].west
        level.x, level.y = west - 30, Map.sections[3].entry[2]
        local man = { x = west + 40, y = level.y, section = 3, kind = "horse", post = { west + 40, level.y }, facing = -1,
            stunned = 0, rest = 0, reload = 1000, charge = 2, heading = math.pi }
        level.enemies, level.breakables = { man }, {}
        level.section, level.barred = 3, { true, true, true }
        for _ = 1, 180 do
            Driver.step()
            assert(man.x > west, "he charged back out")
        end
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
    { "the captain's armor turns the blade, three sets break it, and then a lap kills him", function()
        for _, kinds in ipairs({ { "kegs", "kegs", "kegs" }, { "pots", "kegs", "pots" } }) do
            local level, captain = alone()
            captain.x, captain.y = Map.at(30.9, 4.1) -- away from the courtyard's own kegs and pots
            local function lap()
                level.x, level.y, level.aim = captain.x - level.RADIUS, captain.y, 0
                level:strike()
            end
            lap()
            assert(level.killed == 0 and captain.armor == 3, "the blade got through")
            level.x, level.y = Map.at(27.6, 6.5) -- out of the way
            for i, kind in ipairs(kinds) do
                level.sets = level.sets + 1
                Map.set(level.breakables, kind, captain.x + 12, captain.y, level.sets)
                level:setOff(near(level, captain.x, captain.y))
                level.fresh = {} -- no replacement under his feet
                Driver.wait(0.1)
                assert(captain.stunned > 0, "he was not shaken")
                Driver.wait(5) -- the rest of the set goes too, and breaks no more
                assert(level.killed == 0 and captain.armor == 3 - i, "armor " .. captain.armor .. " after " .. i)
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
                if thing.set then
                    -- A keg reaches him from where it stands; a pot's cloud lies a little further out from its set
                    local x, y, reach = thing.x + 6.5, thing.y + 6.5, level.BLAST
                    if thing.kind == "pots" then
                        x, y = thing.cx + (x > thing.cx and 18 or -18), thing.cy + (y > thing.cy and 18 or -18)
                        reach = level.CLOUD
                    end
                    if (x - captain.x) ^ 2 + (y - captain.y) ^ 2 < reach ^ 2 then reached[thing.set] = true end
                end
            end
        end
        local count = 0
        for _ in pairs(reached) do count = count + 1 end
        assert(count == 4, "he came near " .. count)
    end },
    { "used kegs and pots are replaced after 8 seconds while he has armor, and not after", function()
        local level, captain = alone()
        captain.x, captain.y = Map.at(30.9, 4.1)
        level.x, level.y = Map.at(27.6, 6.5)
        assert(sets(level) == 4, sets(level) .. " sets")
        for _ = 1, 4 do useUp(level, captain.x, captain.y) end
        assert(sets(level) == 0 and captain.armor == 3, "he was too close for this test")
        Driver.waitUntil("fresh ones", 10, function() return sets(level) == 4 end)
        captain.armor = 0
        for _ = 1, 4 do useUp(level, captain.x, captain.y) end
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
            assert(Driver.life(level) == (aside and 6 or 5), Driver.life(level) .. " left")
        end
    end },
    { "his own shot sets off the kegs beside him", function()
        local level, captain = alone()
        local x, y = Map.at(29.3, 5.1)
        captain.x, captain.y, captain.heading, captain.reload = x + 24, y, math.pi, 0
        level.x, level.y = x - 70, y
        level:follow(1)
        Driver.waitUntil("his armor to crack", 4, function() return captain.armor == 2 end)
    end },
    { "no more than two gunners aim at once", function()
        local level = alone()
        for i = 1, 5 do
            local x, y = Map.at(29.6, 4.5 - 0.2 * i)
            table.insert(level.enemies, { x = x, y = y, kind = "gun", reload = 0 })
        end
        local most = 0
        for _ = 1, 300 do
            Driver.step()
            most = math.max(most, level:aiming("gun"))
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
        for _, enemy in ipairs(level.enemies) do assert(enemy.section >= 4, "section " .. enemy.section .. " is back") end
        level.safeFor = 1000
        level.x, level.y = Map.at(27.6, 4.1)
        Driver.waitUntil("the gate to shut", 4, function() return level.shut end)
        lose(level)
        assert(level.shut and level.x > Map.doors.west.x, "not in the fort")
        assert(level:left() == 11 and captainOf(level).armor == 3, "the wrong men")
        Driver.openLevel("ThangLong")
        assert(level.x < Map.at(2, 0) and not level.shut, "opening the level afresh kept the restart point")
    end },
}
