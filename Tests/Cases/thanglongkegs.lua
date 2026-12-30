-- Kegs and pots one by one, flung blasts, the captain's plates, and the speed of the crank
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.enemies, level.shots = { { x = 2000, y = 336 } }, {}
    level.breakables = {}
    return level
end

-- A set of four in open ground east of the horse's start, well clear of it
local function set(level, kind, ux, uy, id)
    local x, y = Map.at(ux or 5.0, uy or 4.1)
    id = id or 50
    local first = #level.breakables + 1
    Map.set(level.breakables, kind, x, y, id)
    return { unpack(level.breakables, first) }, x, y
end

local function booms(level, seconds)
    local times, seen = {}, {}
    for i = 1, seconds * 60 do
        Driver.step()
        for _, strike in ipairs(level.strikes) do
            if strike.burst and not seen[strike] then
                seen[strike] = true
                table.insert(times, { at = i / 60, x = strike.x, y = strike.y })
            end
        end
    end
    return times
end

return {
    { "each keg is its own: a circle round two of them lights those two", function()
        local level = open()
        local kegs, x, y = set(level, "kegs")
        level.x, level.y, level.aim = x - 36 - level.RADIUS, y, 0 -- the ring's right edge just past the left pair
        level:strike()
        local lit = 0
        for _, keg in ipairs(kegs) do lit = lit + (keg.fuse and 1 or 0) end
        assert(lit == 2 and kegs[1].fuse and kegs[3].fuse, lit .. " lit")
    end },
    { "the first goes after the 1 s fuse, the rest are thrown out and blow one after another", function()
        for try = 1, 8 do
            local level = open()
            love.math.setRandomSeed(try) -- after opening, which sets its own seed
            local _, x, y = set(level, "kegs")
            level:light({ unpack(level.breakables) }, level.FUSE)
            local times = booms(level, 3)
            assert(#times == 4, #times .. " blasts")
            assert(math.abs(times[1].at - 1) < 0.05, "the first went at " .. times[1].at)
            assert(times[2].at - times[1].at >= 0.5, "no time to see the second coming")
            for i = 3, 4 do
                local gap = times[i].at - times[i - 1].at
                assert(gap >= 0.08 and gap <= 0.37, "gap " .. gap)
            end
            assert(times[4].at - times[2].at < 0.75, "the blasts do not overlap")
            for i = 2, 4 do
                local best = math.huge -- how far it was thrown from where its keg stood
                for dx = -6.5, 6.5, 13 do
                    for dy = -6.5, 6.5, 13 do
                        local d = math.sqrt((times[i].x - x - dx) ^ 2 + (times[i].y - y - dy) ^ 2)
                        if d >= 19.9 and d <= 45.1 then best = d end
                    end
                end
                assert(best < math.huge, "thrown to a wrong distance")
                assert(Map.dry(times[i].x, times[i].y) and not Map.hit(Map.solids, times[i].x, times[i].y, 7), "into a wall")
            end
        end
    end },
    { "no keg of the map is thrown into a wall or off the ground", function()
        local level = open()
        love.math.setRandomSeed(3)
        level.safeFor = 1000
        for _ = 1, 10 do
            level.breakables = Map.newBreakables()
            for id = 1, Map.sets do
                for _, thing in ipairs(level.breakables) do
                    if thing.set == id and thing.kind == "kegs" then
                        level.flying = {}
                        level:smash(thing)
                        for _, keg in ipairs(level.flying) do
                            assert(Map.dry(keg.x2, keg.y2) and not Map.hit(Map.solids, keg.x2, keg.y2, 7), "set " .. id)
                        end
                        break
                    end
                end
            end
        end
    end },
    { "a shot sets off the one it hits at once, and the rest of the set follow", function()
        local level = open()
        local kegs = set(level, "kegs")
        level.shots = { { x = kegs[1].x - 6, y = kegs[1].y + 6, vx = 65, vy = 0 } }
        Driver.waitUntil("the hit", 1, function() return level.strikes[1] end)
        assert(#level.shots == 0 and #level.flying == 3 and #level.breakables == 0, "the others did not go")
        assert(#booms(level, 2) == 4, "not four blasts")
    end },
    { "pots break one after another into four overlapping clouds that cover about what one did", function()
        local level = open()
        local pots, x, y = set(level, "pots")
        level.shots = { { x = pots[1].x - 6, y = pots[1].y + 6, vx = 65, vy = 0 } }
        Driver.waitUntil("the hit", 1, function() return level.clouds[1] end)
        assert(#level.clouds == 1, "all at once")
        local times, count = { 0 }, 1
        for i = 1, 90 do
            Driver.step()
            while #level.clouds > count do
                count = count + 1
                times[count] = i / 60
            end
        end
        assert(count == 4, count .. " clouds")
        for i = 2, 4 do
            local gap = times[i] - times[i - 1]
            assert(gap >= 0.08 and gap <= 0.37, "gap " .. gap)
        end
        local inside, total = 0, 0 -- the share of the old cloud of 48 that is still covered
        for px = -48, 48, 2 do
            for py = -48, 48, 2 do
                if px * px + py * py < 48 * 48 then
                    total = total + 1
                    if level:inCloud(x + px, y + py) then inside = inside + 1 end
                end
            end
        end
        assert(inside / total > 0.85, "covers " .. inside / total)
        io.stdout:write(string.format("      the four clouds cover %.0f%% of a radius 48 circle\n", 100 * inside / total))
    end },
    { "a thrown keg lights kegs of another set in its reach", function()
        local level = open()
        set(level, "kegs", 5.0, 4.1, 50)
        local other = set(level, "kegs", 5.0, 4.1 + 30 / 70, 51)
        local lit = false
        level.safeFor = 1000
        level:smash(level.breakables[1])
        for _, keg in ipairs(other) do lit = lit or keg.fuse ~= nil end
        assert(lit, "the other set was not lit")
        assert(#booms(level, 4) == 8, "not all eight")
    end },
    { "thrown kegs can wound a rider who stays on the ring", function()
        local level = open()
        local _, x, y = set(level, "kegs")
        level.x, level.y, level.aim = x - level.RADIUS, y, 0
        level:light({ unpack(level.breakables) }, level.FUSE)
        Driver.waitUntil("the first", 2, function() return #level.flying == 3 end)
        assert(Driver.life(level) == 6, "the first blast reached the ring")
        level.x, level.y = level.flying[1].x2, level.flying[1].y2
        Driver.waitUntil("the wound", 2, function() return Driver.life(level) == 5 end)
        -- And without moving to meet one: some throws land on the ring by themselves
        local wounded = 0
        for try = 1, 30 do
            level = open()
            love.math.setRandomSeed(try)
            _, x, y = set(level, "kegs")
            level.x, level.y = x - level.RADIUS, y
            level:light({ unpack(level.breakables) }, 0.1)
            Driver.wait(2)
            if Driver.life(level) < 6 then wounded = wounded + 1 end
        end
        io.stdout:write(string.format("      a rider on the ring was wounded in %d of 30 tries\n", wounded))
        assert(wounded > 0, "keeping the kegs in the middle is still always safe")
    end },
    { "one set breaks one plate at most, however many of it reach the captain, and so does a thrown pot", function()
        local level = open()
        local x, y = Map.at(5.0, 4.1)
        local captain = { x = x, y = y, kind = "captain", armor = 3, stunned = 0, reload = 1000, pause = 1000, beat = 1,
            heading = 0, facing = -1 }
        level.enemies = { captain }
        level.x, level.y = x - 150, y
        set(level, "kegs", 5.0, 4.1, 60)
        level:smash(level.breakables[1])
        -- The thrown ones all land on him
        for _, keg in ipairs(level.flying) do keg.x2, keg.y2 = captain.x, captain.y end
        Driver.wait(2)
        assert(captain.armor == 2 and level.killed == 0, "kegs: armor " .. captain.armor)
        set(level, "pots", 5.0, 4.1, 61)
        level:setOff(level.breakables[1])
        Driver.wait(2)
        assert(captain.armor == 1, "pots: armor " .. captain.armor)
        level.clouds = {}
        level.pots = { { x1 = x, y1 = y, x2 = x, y2 = y, age = 0 } }
        Driver.wait(3)
        assert(captain.armor == 0 and level.killed == 0, "a thrown pot: armor " .. captain.armor)
    end },
    { "a lap on the keyboard takes about 1.3 s, and about 2.3 s when slowed", function()
        for _, one in ipairs({ { false, 1.3 }, { true, 2.275 } }) do
            local level = open()
            level.x, level.y = Map.at(5.0, 4.1)
            local slowed = level.slowed
            if one[1] then level.slowed = function() return true end end
            Driver.hold("f")
            Driver.hold("k")
            local frames, wound = 0, 0
            Driver.waitUntil("the lap", 6, function()
                frames = frames + 1
                wound = math.max(wound, level:windUp())
                return level.strikes[1]
            end)
            Driver.release("k")
            Driver.release("f")
            level.slowed = slowed
            assert(math.abs(frames / 60 - one[2]) < 0.1, "took " .. frames / 60)
            assert(wound > 0.8, "no wind-up")
        end
    end },
}
