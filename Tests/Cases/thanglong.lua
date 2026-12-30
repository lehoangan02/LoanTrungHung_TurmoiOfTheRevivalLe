local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.enemies, level.shots = {}, {}
    level.enemies[1] = { x = 2000, y = 336 } -- someone far off, so the level is not already won
    return level
end

local function still(x, y)
    return { x = x, y = y }
end

-- Turn the crank with the button up until the ring points at `aim`
local function aimAt(level, aim)
    local function off() return (aim - level.aim + math.pi) % (2 * math.pi) - math.pi end
    local key = off() > 0 and "k" or "j"
    Driver.holdUntil(key, "aiming", 5, function() return math.abs(off()) < 0.06 end)
end

-- Hold the button and crank until the condition is true
local function ride(description, condition)
    Driver.hold("f")
    Driver.holdUntil("k", description, 5, condition)
    Driver.release("f")
    Driver.wait(0.05)
end

local function find(level, kind)
    for _, thing in ipairs(level.breakables) do
        if thing.kind == kind then return thing end
    end
end

local function horseman(x, y)
    return { x = x, y = y, kind = "horse", facing = -1, rest = 0, reload = 0, stunned = 0 }
end

-- Put the horse where the ring has `thing` in its middle
local function besideRing(level, thing)
    local x, y = thing.x + thing.w / 2, thing.y + thing.h / 2
    level.x, level.y, level.aim = x - level.RADIUS, y, 0
    return x, y
end

return {
    { "with the button up the crank only swings the ring round the horse", function()
        local level = open()
        local x, y, aim = level.x, level.y, level.aim
        Driver.hold("k")
        Driver.wait(0.5)
        Driver.release("k")
        assert(level.x == x and level.y == y, "the horse moved")
        assert(level.aim - aim > 1, "the ring did not swing")
    end },
    { "with the button held the horse rides the ring, and stays put when let go", function()
        local level = open()
        local x, y = level.x, level.y
        local cx, cy = level:center()
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(0.5)
        Driver.release("k")
        assert(math.abs(level.y - y) > 10 or math.abs(level.x - x) > 10, "the horse stood still")
        local cx2, cy2 = level:center()
        assert(math.abs(cx - cx2) < 0.01 and math.abs(cy - cy2) < 0.01, "the ring moved")
        x, y = level.x, level.y
        Driver.release("f")
        Driver.wait(0.2)
        assert(level.x == x and level.y == y, "the horse moved after letting go")
        assert(level.lap == 0, "the trail stayed")
    end },
    { "a lap takes two crank turns, but aiming takes two thirds of one, and J and K aim as much faster", function()
        local level = open()
        local InputManager = require("Game.Input.InputManager")
        local function crankOnce()
            InputManager.sensorTurn = 2 * math.pi / 60
            for _ = 1, 60 do Driver.step() end
            InputManager.sensorTurn = 0
        end
        local aim = level.aim
        InputManager.sensorTurn = 2 * math.pi / 90 -- two thirds of a turn in the same second
        for _ = 1, 60 do Driver.step() end
        InputManager.sensorTurn = 0
        assert(math.abs(level.aim - aim - 2 * math.pi) < 0.01, "aimed " .. (level.aim - aim))
        local before = level.aim
        Driver.hold("k")
        for _ = 1, 30 do Driver.step() end
        Driver.release("k")
        local keyed = level.aim - before
        assert(math.abs(keyed - 0.5 * math.pi * 1.5) < 0.01, "keys aimed " .. keyed)
        InputManager.sensorTurn = -keyed / 1.5 / 30 -- back again, so the ride starts where it did
        for _ = 1, 30 do Driver.step() end
        InputManager.sensorTurn = 0
        Driver.hold("f")
        crankOnce()
        Driver.release("f")
        assert(math.abs(level.killed) == 0 and #level.strikes == 0, "lapped in one turn")
        assert(math.abs(level.aim - aim - 3 * math.pi) < 0.01, "rode " .. level.aim)
    end },
    { "the camera holds still while riding and returns to the horse after", function()
        local level = open()
        Driver.wait(1)
        local x, y = level.camera.x, level.camera.y
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(0.7)
        assert(level.camera.x == x and level.camera.y == y, "the camera moved")
        Driver.release("k")
        Driver.release("f")
        Driver.wait(1)
        assert(math.abs(level.camera.x - math.max(0, level.x - 90)) < 1
            and math.abs(level.camera.y - (level.y - 125)) < 1, "the camera did not come back")
    end },
    { "cranking back unwinds the trail", function()
        local level = open()
        local x, y = level.x, level.y
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(0.5)
        Driver.release("k")
        local lap = level.lap
        Driver.hold("j")
        Driver.wait(0.5)
        Driver.release("j")
        Driver.release("f")
        assert(lap > 1 and math.abs(level.lap) < 0.2, "lap " .. lap)
        assert(math.abs(level.x - x) < 4 and math.abs(level.y - y) < 4, "not back at the start")
    end },
    { "a full lap kills the soldiers inside the ring, and only those", function()
        local level = open()
        local inside, outside = still(level:center()), still(2000, 336)
        level.enemies = { inside, outside }
        ride("a lap", function() return level.killed == 1 end)
        assert(#level.enemies == 1 and level.enemies[1] == outside, "killed the wrong one")
    end },
    { "two half laps with the button let go between do not kill", function()
        local level = open()
        level.enemies[2] = still(level:center())
        for _ = 1, 2 do
            ride("half a lap", function() return level.lap > math.pi * 1.1 end)
        end
        assert(level.killed == 0, "killed without a closed ring")
    end },
    { "the ring swings out over the mud only as far as a bent path can still be ridden, and the horse rides through it", function()
        local level = open()
        local x = Map.at(19.8, 0)
        local top = Map.banks(x)
        level.x, level.y, level.aim = x, top - 10, 0 -- on the mud already
        Driver.hold("j") -- swing up, towards the paddies
        Driver.wait(2)
        Driver.release("j")
        local _, cy = level:center()
        local most = Map.EDGE - 19 -- the tightest a bend may be, short of the water
        assert(cy < top - most + 5 and cy > top - most - 3, "middle of the ring at " .. cy .. ", bank at " .. top)
        Driver.hold("f")
        Driver.holdUntil("j", "into the mud", 5, function() return level.y < top - 15 end)
        Driver.release("f")
    end },
    { "a lap fits even with the middle of the ring at the edge of the dry ground", function()
        local level = open()
        local x = Map.at(20.6, 0)
        level.x, level.y, level.aim = x, Map.banks(x) + 38 + 1, -math.pi / 2
        ride("a lap at the water", function() return #level.strikes > 0 end)
    end },
    { "deep water, fences and the fort's walls stop the horse", function()
        local function openAt(ux, uy)
            local x, y = Map.at(ux, uy)
            return Map.canRide(x, y, {})
        end
        assert(not openAt(3, 8), "rode into the paddy")
        local x = Map.at(6.25, 0)
        for _, uy in ipairs({ 0.8, 2, 3.3, 5, 6.6, 7.4 }) do
            assert(not openAt(6.25, uy), "through F2 at " .. uy)
        end
        assert(openAt(6.25, 4.1), "the gap in F2 is shut")
        assert(not openAt(26.6, 6), "through the fort's wall")
        assert(openAt(26.6, 4.1), "the fort's gate is shut")

        local level = open()
        level.x, level.y = Map.at(6.0, 3)
        level.jumps = 0 -- with one left he would jump it
        level.aim = math.pi / 2
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(3)
        Driver.release("k")
        Driver.release("f")
        assert(level.x < x and level.x > x - 18, "the fence did not stop him: " .. level.x - x)
    end },
    { "every place to fight has room to close a circle", function()
        for name, span in pairs({ ["F1 to F2"] = { 4.2, 6.15 }, ["F2 to F3"] = { 6.35, 11.25 },
            ["F3 to F4"] = { 11.45, 13.75 }, ["F4 to F5"] = { 13.95, 16.9 }, ["the stakes"] = { 17.1, 23 },
            ["the courtyard"] = { 26.95, 35 } }) do
            local room = Map.lapRoom(span[1], span[2], 38)
            print(string.format("room for a lap, %s: %d%%", name, room * 100))
            assert(room >= 0.25, name .. " has room for a lap in only " .. math.floor(room * 100) .. "%")
        end
    end },
    { "riding only in circles, the horse can get from the gate to the river", function()
        local crates = {} -- kegs and pots never stop the horse, and leaving them out is much quicker
        for _, thing in ipairs(Map.breakables) do
            if thing.kind == "crate" then table.insert(crates, thing) end
        end
        local R = 38
        local seen, queue, head = {}, { { Map.start[1], Map.start[2], 0 } }, 1
        local rides
        while queue[head] and not rides do
            local x, y, count = unpack(queue[head])
            head = head + 1
            for k = 0, 15 do
                local a = k * math.pi / 8
                local cx, cy = x + math.cos(a) * R, y + math.sin(a) * R
                if Map.dry(cx, cy) then
                    for way = -1, 1, 2 do
                        for i = 1, 31 do
                            local at = a + math.pi + way * i * 0.1
                            local nx, ny = cx + math.cos(at) * R, cy + math.sin(at) * R
                            if not Map.canRide(nx, ny, crates) then break end
                            local key = math.floor(nx / 10) * 1000 + math.floor(ny / 10)
                            if not seen[key] then
                                seen[key] = true
                                table.insert(queue, { nx, ny, count + 1 })
                                if nx > Map.exit[1] - 20 and math.abs(ny - Map.exit[2]) < 60 then rides = count + 1 end
                            end
                        end
                    end
                end
            end
        end
        assert(rides, "no way through")
        assert(rides < 45, rides .. " rides is too long a way")
    end },
    { "plants and rocks stand on the field or its mud bank, and only boulders and bamboo stop the horse", function()
        local count = { boulder = 0, bamboo = 0, bush = 0, rock = 0 }
        for _, list in ipairs({ Map.solids, Map.plants }) do
            for _, thing in ipairs(list) do
                if count[thing.kind] then
                    count[thing.kind] = count[thing.kind] + 1
                    local x, y = thing.x + (thing.w or 0) / 2, thing.y + (thing.h or 0) / 2
                    assert(Map.dry(x, y, Map.MUD), thing.kind .. " in the water at " .. x)
                    if thing.w then assert(not Map.canRide(x, y, {}), "rode through " .. thing.kind) end
                end
            end
        end
        for kind, number in pairs(count) do assert(number >= 5, "only " .. number .. " of " .. kind) end
    end },
    { "nothing on the map overlaps, and fences, dikes and plants keep apart", function()
        -- How wide each thing is drawn, half to each side, and how deep it stands
        local WIDE = { boulder = 16, bamboo = 15, bush = 14, rock = 8, kegs = 13, pots = 13, cuma = 14, crate = 8,
            wood = 7, iron = 7, barricade = 27 }
        local PLANT = { boulder = true, bamboo = true, bush = true, rock = true }
        local things = {}
        for _, list in ipairs({ Map.solids, Map.breakables, Map.plants }) do
            for _, r in ipairs(list) do
                local w, h = r.w or 0, r.h or 0
                if WIDE[r.kind] then
                    table.insert(things, { kind = r.kind, set = r.set, x = r.x + w / 2, half = WIDE[r.kind], top = r.y, bottom = r.y + h })
                end
            end
        end
        local problems = {}
        for i, a in ipairs(things) do
            for k = i + 1, #things do
                local b = things[k]
                local apart = math.abs(a.x - b.x)
                local across = apart - a.half - b.half
                local deep = math.max(a.top, b.top) - math.min(a.bottom, b.bottom)
                local both = PLANT[a.kind] and PLANT[b.kind]
                local crates = a.kind == "crate" and b.kind == "crate"
                -- Plants may grow close together; everything else needs air round it
                local set = a.set and a.set == b.set -- the four of a set stand together
                if not crates and not set and (both and apart < 9 and deep < 3 or not both and across < 8 and deep < 10) then
                    table.insert(problems, string.format("%s and %s at %.2f, %.2f", a.kind, b.kind,
                        a.x / 70 - 0.9, 8.9 - a.bottom / 70))
                end
            end
            for _, dike in ipairs(Map.dikes) do
                local x = Map.at(dike[1], 0)
                local top, bottom = Map.banks(x)
                local beside = dike[3] > 0 and a.top < top + 6 or dike[3] < 0 and a.bottom > bottom - 6
                if beside and math.abs(a.x - x) < a.half + dike[2] / 2 then
                    table.insert(problems, string.format("%s on the dike at %.2f", a.kind, dike[1]))
                end
            end
        end
        assert(#problems == 0, table.concat(problems, "\n"))
    end },
    { "fences stop short of the bank, and nobody can slip round their ends", function()
        for _, fence in ipairs(Map.fences) do
            local x = Map.at(fence[1], 0)
            local top, bottom = Map.banks(x)
            for _, r in ipairs(Map.solids) do
                if (r.kind == "wood" or r.kind == "iron") and math.abs(r.x + r.w / 2 - x) < 1 then
                    assert(r.y > top + 8 and r.y + r.h < bottom - 8, "the fence at " .. fence[1] .. " reaches the bank")
                end
            end
            for y = bottom - 14, bottom + Map.EDGE do
                assert(not Map.canRide(x, y, {}), "round the south end of the fence at " .. fence[1])
            end
            for y = top - Map.EDGE, fence.north and top + 14 or 0 do
                assert(not Map.canRide(x, y, {}), "round the north end of the fence at " .. fence[1])
            end
        end
    end },
    { "bamboo in front of the horse fades, so it never hides him", function()
        local level = open()
        local Art = require("Game.Levels.ThangLong.Art")
        for _, r in ipairs(Map.solids) do
            if r.kind == "bamboo" then
                for _, behind in ipairs({ true, false }) do
                    local y = r.y + (behind and -20 or 30)
                    local faded = 0
                    for _, p in ipairs(Art.standing(r.x - 100, r.y - 120, {}, { { x = r.x, y = y } })) do
                        if p.hides and p.x == r.x + r.w / 2 and p.base == r.y + r.h and p.faded then faded = faded + 1 end
                    end
                    assert(faded == (behind and 1 or 0), "wrong fading at " .. r.x)
                end
            end
        end
    end },
    { "View > Level Map draws the whole map and leaves the game as it was", function()
        local level = open()
        local camera, x, y = level.camera, level.x, level.y
        local picture, width, height = level:overview()
        assert(width == Map.width and height == Map.height, "wrong size")
        assert(picture:getWidth() == width * 2 and picture:getHeight() == height * 2, "wrong number of pixels")
        assert(level.camera == camera and level.x == x and level.y == y, "the game changed")
        local r = picture:getPixel(width, height)
        assert(r > 0, "nothing drawn in the middle")
    end },
    { "soldiers can walk from the gate to the river", function()
        local way = Map.wayTo(Map.exit[1], Map.exit[2])
        local x, y = Map.start[1], Map.start[2]
        for _ = 1, 1000 do
            local nx, ny = Map.nextStep(way, x, y)
            if not nx then break end
            x, y = nx, ny
        end
        assert(math.abs(x - Map.exit[1]) < 11 and math.abs(y - Map.exit[2]) < 11, "stuck at " .. x .. ", " .. y)
    end },
    { "a lap round kegs lights a fuse, and the first blast spares a rider on the ring", function()
        local level = open()
        local kegs = find(level, "kegs")
        local x, y = kegs.cx, kegs.cy
        level.x, level.y, level.aim = x - level.RADIUS, y, 0
        ride("a lap", function() return kegs.fuse end)
        -- A man right beside whichever keg is due first
        local first
        for _, thing in ipairs(level.breakables) do
            if thing.set == kegs.set and (not first or thing.fuse < first.fuse) then first = thing end
        end
        table.insert(level.enemies, still(first.x + 6, first.y + 6))
        local count = #level.breakables
        Driver.wait(0.7)
        assert(#level.breakables == count and level.killed == 0, "it went up too early")
        Driver.waitUntil("the blast", 1, function() return level.killed == 1 end)
        assert(Driver.life(level) == 6, "the first blast hurt a rider on the ring")
    end },
    { "the horse rides through kegs and pots without breaking them", function()
        for _, kind in ipairs({ "kegs", "pots" }) do
            local level = open()
            local thing = find(level, kind)
            local x, y = thing.x + 13, thing.y + 13
            -- A ring whose edge runs through the middle of them
            level.x, level.y, level.aim = x - 38, y - 38, 0
            ride("through the " .. kind, function() return level.x > x - 3 and level.y > y - 3 end)
            assert(find(level, kind) == thing and not thing.fuse, "riding over them set them off")
        end
    end },
    { "what stands lower on the screen is drawn in front", function()
        local level = open()
        local Art = require("Game.Levels.ThangLong.Art")
        local pots = find(level, "pots")
        local drawn = {}
        local soldier, rider, sorted = Art.soldier, Art.rider, Art.drawSorted
        Art.soldier = function(_, y) table.insert(drawn, y + 6) end
        Art.rider = function(_, y) table.insert(drawn, y + 11) end
        Art.drawSorted = function(list)
            sorted(list)
            for i = 2, #list do assert(list[i - 1].base <= list[i].base, "drawn out of order") end
        end
        level.x, level.y = pots.x - 38, pots.y + 13
        level:follow(1)
        level.enemies = { still(level.x, level.y + 20), still(level.x, level.y - 20) }
        local ok, problem = pcall(level.paint, level)
        Art.soldier, Art.rider, Art.drawSorted = soldier, rider, sorted
        assert(ok, problem)
        assert(#drawn == 3 and drawn[1] < drawn[2] and drawn[2] < drawn[3], "men and horse out of order")
    end },
    { "kegs hurt a rider who stays too close", function()
        local level = open()
        local kegs = find(level, "kegs")
        level.x, level.y = kegs.x - 8, kegs.y + 13
        kegs.fuse = 0.1
        Driver.waitUntil("the wound", 1, function() return Driver.life(level) == 5 end)
    end },
    { "a shot sets off kegs and breaks pots at once", function()
        for _, kind in ipairs({ "kegs", "pots" }) do
            local level = open()
            local thing = find(level, kind)
            level.shots = { { x = thing.x - 10, y = thing.y + 6, vx = 65, vy = 0 } }
            Driver.waitUntil("the shot to hit the " .. kind, 1, function() return find(level, kind) ~= thing end)
            assert(#level.shots == 0, "the shot flew on")
            assert(kind == "kegs" and level.strikes[1] or #level.clouds == 1, "nothing came of it")
        end
    end },
    { "a lap round pots lets out a cloud that stuns men, then clears", function()
        local level = open()
        local pots = find(level, "pots")
        local x, y = besideRing(level, pots)
        local gunner = still(x + 44, y) -- just outside the ring
        gunner.kind, gunner.reload = "gun", 0.5
        ride("a lap", function() return #level.clouds == 1 end)
        table.insert(level.enemies, gunner)
        level.x = level.x - 20 -- in his range, out of the cloud
        level.shots = {}
        Driver.wait(3)
        assert(gunner.stunned > 0 and not gunner.aiming and #level.shots == 0, "he fought on")
        Driver.waitUntil("the cloud to clear", 2, function() return #level.clouds == 0 end)
        Driver.waitUntil("him to fight again", 3, function() return gunner.aiming end)
    end },
    { "a lap takes three and a half crank turns in a cloud or on caltrops", function()
        local InputManager = require("Game.Input.InputManager")
        for _, place in ipairs({ "cloud", "caltrops" }) do
            local level = open()
            if place == "cloud" then
                level.clouds = { { x = level.x, y = level.y, age = 0 } }
            else
                level.x, level.y = Map.patches[2].x, Map.patches[2].y
                level.aim = 0
            end
            local aim = level.aim
            Driver.hold("f")
            InputManager.sensorTurn = 2 * math.pi / 60
            for _ = 1, 20 do Driver.step() end
            InputManager.sensorTurn = 0
            Driver.release("f")
            local rode = level.aim - aim
            assert(math.abs(rode - 2 * math.pi / 3 / 3.5) < 0.02, place .. ": rode " .. rode)
        end
    end },
    { "the iron spikes wound the horse, but wooden fences do not", function()
        for ux, hearts in pairs({ [13.85] = 5, [6.25] = 6 }) do
            local level = open()
            level.x, level.y = Map.at(ux - 0.25, 2.6)
            level.aim = math.pi / 2
            Driver.hold("f")
            Driver.hold("k")
            Driver.wait(1)
            Driver.release("k")
            Driver.release("f")
            assert(Driver.life(level) == hearts, Driver.life(level) .. " left at the fence at " .. ux)
        end
    end },
    { "a lap breaks the crates inside the ring", function()
        local level = open()
        local crates = #level.breakables
        local crate = find(level, "crate")
        level.x, level.y, level.aim = crate.x + 8 - 38, crate.y + 8, 0
        level.breakables = { crate }
        assert(crates > 20, "crates missing")
        ride("a lap", function() return not find(level, "crate") end) -- the stakes behind him stay
    end },
    { "the men fall one after another as the blade comes round, and the bodies fade", function()
        local level = open()
        local cx, cy = level:center()
        for _, at in ipairs({ { 0, -20 }, { 20, 0 }, { 0, 20 } }) do
            table.insert(level.enemies, still(cx + at[1], cy + at[2]))
        end
        Driver.hold("f")
        Driver.holdUntil("k", "the strike", 5, function() return level.strikes[1] end)
        Driver.release("f")
        local strike = level.strikes[1]
        assert(#strike.bodies == 3 and #level.enemies == 1, "wrong men")
        table.sort(strike.bodies, function(a, b) return a.at < b.at end)
        assert(strike.bodies[1].at < strike.bodies[2].at and strike.bodies[2].at < strike.bodies[3].at, "all at once")
        Driver.waitUntil("the last to be hit", 1, function() return strike.bodies[3].hit end)
        Driver.waitUntil("the bodies to go", 7, function() return #level.strikes == 0 end)
    end },
    { "the beard trails behind the horse and hangs straight again at rest", function()
        local level = open()
        local function lean() return level.beard[6].x - level.beard[0].x end
        Driver.wait(1)
        assert(math.abs(lean()) < 2, "crooked at rest: " .. lean())
        local most = 0
        Driver.hold("f")
        Driver.hold("k")
        for _ = 1, 60 do
            Driver.step()
            most = math.max(most, math.abs(lean()))
        end
        Driver.release("k")
        Driver.release("f")
        assert(most > 6, "it only moved " .. most)
        Driver.wait(3)
        assert(math.abs(lean()) < 2, "still swinging: " .. lean())
    end },
    { "gunners off the screen hold their fire", function()
        local level = open()
        local gunner = still(level.x, level.y + 130) -- close enough to shoot, but below the screen
        gunner.kind, gunner.reload = "gun", 0
        level.enemies = { gunner }
        Driver.wait(2)
        assert(not gunner.aiming and #level.shots == 0, "shot from out of sight")
    end },
    { "a thrower lobs a pot at where the horse stands, over a fence, and its cloud slows him", function()
        local level = open()
        level.x, level.y = Map.at(12.0, 5.2)
        level:follow(1)
        local thrower = still(Map.at(10.85, 5.4)) -- F3 stands between them, and he is still on the screen
        thrower.kind, thrower.reload = "pot", 0
        level.enemies = { thrower }
        Driver.waitUntil("the wind-up", 1, function() return thrower.aiming end)
        Driver.waitUntil("the throw", 2, function() return level.pots[1] end)
        Driver.waitUntil("the cloud", 2, function() return level.clouds[1] end)
        assert(level:slowed(), "it missed a horse that stood still")
        assert(Driver.life(level) == 6, "the pot itself hurt")
        Driver.waitUntil("the cloud to clear", 6, function() return not level:slowed() end)
    end },
    { "a pot misses a rider who moves on, and killing the thrower first stops the throw", function()
        local level = open()
        local thrower = still(level.x + 100, level.y)
        thrower.kind, thrower.reload = "pot", 0
        level.enemies = { thrower }
        Driver.waitUntil("the throw", 3, function() return level.pots[1] end)
        level.y = level.y + 60
        Driver.waitUntil("the cloud", 2, function() return level.clouds[1] end)
        assert(not level:slowed(), "it followed him")
        level = open()
        thrower = still(level:center())
        thrower.x = thrower.x + 10
        thrower.kind, thrower.reload = "pot", 0.1
        level.enemies = { thrower, level.enemies[1] }
        Driver.waitUntil("the wind-up", 1, function() return thrower.aiming end)
        level:strike()
        Driver.wait(2)
        assert(#level.pots == 0 and #level.clouds == 0, "a dead man threw")
    end },
    { "a horseman rears, charges and wounds a rider who stays put, then rests", function()
        local level = open()
        local man = horseman(level.x + 120, level.y)
        level.enemies = { man }
        Driver.waitUntil("him to rear", 1, function() return man.aiming end)
        Driver.waitUntil("the charge", 2, function() return man.charge end)
        assert(Driver.life(level) == 6, "hurt before the charge")
        Driver.waitUntil("the wound", 3, function() return Driver.life(level) == 5 end)
        assert(not man.charge and man.rest > 1, "no rest after the charge")
        Driver.wait(1.5)
        assert(Driver.life(level) == 5, "hurt again while he rested")
    end },
    { "a horseman fixes his direction as he rears, so a rider who steps aside is missed", function()
        local level = open()
        local man = horseman(level.x + 120, level.y)
        level.enemies = { man }
        Driver.waitUntil("the rearing", 2, function() return man.aiming end)
        local heading = man.heading
        level.x, level.y = level.x, level.y + 45
        Driver.waitUntil("the charge", 2, function() return man.charge end)
        local x, y = man.x, man.y
        Driver.waitUntil("the end of the charge", 4, function() return not man.charge end)
        assert(man.heading == heading, "he turned")
        assert(math.abs((man.x - x) * math.sin(heading) - (man.y - y) * math.cos(heading)) < 0.01, "not straight")
        assert(math.abs(man.x - (x - 165)) < 3, "he charged " .. (x - man.x) .. " px")
        assert(Driver.life(level) == 6, "he turned on the spot")
    end },
    { "a charge keeps one direction from the rearing to the end, however the rider circles", function()
        local level = open()
        local man = horseman(level.x + 120, level.y)
        level.enemies = { man }
        Driver.waitUntil("the rearing", 2, function() return man.aiming end)
        local heading, facing, x, y = man.heading, man.facing, man.x, man.y
        Driver.hold("f")
        Driver.hold("k")
        local frames = 0
        Driver.waitUntil("the end of the charge", 4, function()
            frames = frames + 1
            assert(man.heading == heading and man.facing == facing, "he turned")
            local off = (man.x - x) * math.sin(heading) - (man.y - y) * math.cos(heading)
            assert(math.abs(off) < 0.01, "off his line by " .. off)
            return frames > 1 and not man.aiming and not man.charge
        end)
        Driver.release("k")
        Driver.release("f")
    end },
    { "stakes and caltrops stop a charging horseman, and then a lap kills him", function()
        for _, trap in ipairs({ "cuma", "caltrops" }) do
            local level = open()
            level.safeFor = 1000
            local x, y
            if trap == "caltrops" then
                x, y = Map.patches[2].x, Map.patches[2].y
            else
                for _, r in ipairs(Map.solids) do
                    if r.kind == "cuma" and not x then x, y = r.x + r.w / 2, r.y + r.h / 2 end
                end
            end
            level.x, level.y = x - 55, y
            level:follow(1)
            local man = horseman(x + 60, y)
            level.enemies = { man }
            Driver.waitUntil("him to run onto the " .. trap, 5, function() return man.stunned > 1 end)
            level.x, level.y, level.aim = man.x - 38, man.y, 0
            level:strike()
            assert(level.killed == 1, "a lap did not kill him")
        end
    end },
    { "a gunner takes aim, then the shot hurts", function()
        local level = open()
        local gunner = still(level.x + 60, level.y)
        gunner.kind, gunner.reload = "gun", 0
        level.enemies = { gunner }
        Driver.waitUntil("the warning", 1, function() return gunner.aiming end)
        Driver.waitUntil("the hit", 4, function() return Driver.life(level) == 5 end)
    end },
    { "six spear wounds lose, a plate and five hearts, and Retry starts again", function()
        local level = open()
        for _ = 1, 6 do
            level.enemies = { still(level.x, level.y), still(2000, 336) }
            Driver.wait(1.6)
        end
        assert(level.isLost, "still alive with " .. level.hearts)
        level.enemies = {}
        Driver.wait(2)
        Driver.confirm()
        Driver.waitUntil("a fresh start", 5, function() return Driver.life(level) == 6 end)
    end },
}
