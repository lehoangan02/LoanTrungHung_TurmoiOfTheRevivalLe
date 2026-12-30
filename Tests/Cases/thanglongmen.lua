-- The sixty men of Thăng Long: where they start, how they drift, notice the horse and forget it
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Men = require("Game.Levels.ThangLong.Men")

local function open(ux, uy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1000
    if ux then level:startAt(ux, uy) end
    return level
end

local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- A man who has noticed nothing, `dx, dy` from the horse, in the horse's section
local function man(level, kind, dx, dy)
    local x, y = level.x + dx, level.y + dy
    return { x = x, y = y, kind = kind or "spear", section = level.section, home = { x, y }, reload = 1000, stunned = 0 }
end

-- The horse in open ground in the first section, with these men only
local function field(...)
    local level = open(5.0, 4.1)
    level.enemies, level.shots, level.pots = {}, {}, {}
    for _, one in ipairs({ ... }) do
        local enemy = man(level, one[1], one[2], one[3])
        table.insert(level.enemies, enemy)
    end
    return level, unpack(level.enemies)
end

local function noticedMan(level, dx, dy)
    local enemy = man(level, "spear", dx, dy)
    enemy.awake, enemy.sees = true, true
    level.enemies = { enemy }
    return enemy
end

return {
    { "sixty men, by section and by kind as agreed, mixed in every section", function()
        local level = open()
        local sections, kinds, ambushers, each = {}, {}, 0, {}
        for _, enemy in ipairs(level.enemies) do
            sections[enemy.section] = (sections[enemy.section] or 0) + 1
            kinds[enemy.kind] = (kinds[enemy.kind] or 0) + 1
            each[enemy.section] = each[enemy.section] or {}
            each[enemy.section][enemy.kind] = true
            if enemy.hiding then
                ambushers = ambushers + 1
                assert(enemy.section > 1 and enemy.section < 6, "a bush in section " .. enemy.section)
            end
            assert(enemy.kind ~= "horse" or enemy.section >= 5, "a horseman in section " .. enemy.section)
        end
        assert(table.concat(sections, " ") == "6 14 8 8 13 11", table.concat(sections, " "))
        assert(kinds.spear == 32 and ambushers == 10 and kinds.gun == 14 and kinds.pot == 6 and kinds.horse == 7
            and kinds.captain == 1, "wrong kinds")
        for number, mixed in ipairs(each) do
            local count = 0
            for _ in pairs(mixed) do count = count + 1 end
            assert(count >= 2, "one kind only in section " .. number)
        end
    end },
    { "every man has a patch of his own, 60 px from any other, on open ground away from the way in", function()
        local places = Men.places()
        local least = math.huge
        for i, a in ipairs(places) do
            assert(Map.canStand(a.x, a.y) and not Map.patchAt(a.x, a.y), "bad ground at " .. a.x .. ", " .. a.y)
            for _, section in ipairs(Map.sections) do
                assert(math.sqrt((a.x - section.entry[1]) ^ 2 + (a.y - section.entry[2]) ^ 2) >= 60, "on the way in")
                assert(not (math.abs(a.x - section.west) < 20), "in a gap")
            end
            for k = i + 1, #places do least = math.min(least, far(a, places[k])) end
        end
        assert(least >= 60, "two patches " .. least .. " apart")
        io.stdout:write(string.format("      nearest two patches: %.1f px\n", least))
        local first = {}
        for i, enemy in ipairs(open().enemies) do first[i] = { enemy.x, enemy.y } end
        for i, enemy in ipairs(open().enemies) do
            assert(enemy.x == first[i][1] and enemy.y == first[i][2], "they stand elsewhere the second time")
        end
    end },
    { "every man moves within 3 s, keeps to his patch and never in step; men in bushes stay still", function()
        local level = open()
        local start, moved = {}, {}
        for _, enemy in ipairs(level.enemies) do start[enemy] = { x = enemy.x, y = enemy.y } end
        for _ = 1, 180 do
            Driver.step()
            for enemy, from in pairs(start) do
                if far(enemy, from) > 3 then moved[enemy] = true end
            end
        end
        for enemy, from in pairs(start) do
            if enemy.hiding then
                assert(far(enemy, from) == 0, "a man crept out of his bush")
            else
                assert(moved[enemy], "a " .. enemy.kind .. " of section " .. enemy.section .. " stood still")
            end
        end
        local furthest = 0
        for _ = 1, 60 * 30 do
            Driver.step()
            for enemy, from in pairs(start) do
                if enemy.kind ~= "captain" then furthest = math.max(furthest, far(enemy, from)) end
            end
        end
        assert(furthest < 70, "one strayed " .. furthest)
        local legs, count = {}, 0
        for _, enemy in ipairs(level.enemies) do
            local key = enemy.leg and string.format("%.2f", enemy.leg)
            if key and not legs[key] then legs[key], count = true, count + 1 end
        end
        assert(count > 30, "they move in step: " .. count)
    end },
    { "a drifting man walks 15 to 25 px/s, gunners slower; horsemen pace long lines", function()
        local level = field({ "spear", 0, -125 }, { "gun", 60, 125 }, { "horse", 5, -135 })
        level.follow(level, 1)
        local walked, seconds = { 0, 0, 0 }, 40
        local minx, maxx, miny, maxy = 1e9, -1e9, 1e9, -1e9
        for _ = 1, 60 * seconds do
            local before = {}
            for i, enemy in ipairs(level.enemies) do before[i] = { x = enemy.x, y = enemy.y } end
            Driver.step()
            for i, enemy in ipairs(level.enemies) do walked[i] = walked[i] + far(enemy, before[i]) end
            local horse = level.enemies[3]
            minx, maxx = math.min(minx, horse.x), math.max(maxx, horse.x)
            miny, maxy = math.min(miny, horse.y), math.max(maxy, horse.y)
        end
        local spear, gun, horse = walked[1] / seconds, walked[2] / seconds, walked[3] / seconds
        assert(spear > 14 and spear <= 25, "spearman " .. spear)
        assert(gun < spear - 3, "gunner " .. gun .. " against " .. spear)
        assert(horse > 15 and horse <= 25, "horseman " .. horse)
        assert(maxx - minx > 60 and maxx - minx > 2 * (maxy - miny), "no long line: " .. (maxx - minx) .. " by " .. (maxy - miny))
    end },
    { "the captain walks his beat from the start", function()
        local level = open()
        local captain
        for _, enemy in ipairs(level.enemies) do captain = enemy.kind == "captain" and enemy or captain end
        local x, y = captain.x, captain.y
        Driver.wait(4)
        assert(not captain.awake and far(captain, { x = x, y = y }) > 20, "he stood")
    end },
    { "he notices the horse within 50 px in clear sight, hops, and wakes nobody else", function()
        local level, near, other = field({ "spear", 0, -45 }, { "spear", 0, -100 })
        Driver.step()
        assert(near.awake and near.hop > 0, "he did not notice, or did not hop")
        assert(not other.awake, "one man woke another")
        level, near = field({ "spear", 0, -58 })
        Driver.step()
        assert(not near.awake, "noticed at 58 px")
        level, near = field({ "spear", 0, -45 })
        table.insert(level.breakables, { kind = "crate", x = level.x - 8, y = level.y - 30, w = 16, h = 16 })
        Driver.step()
        assert(not near.awake, "saw through a crate")
    end },
    { "a man in a section ahead notices nothing, and hurts nobody who has not been noticed by him", function()
        local level, ahead = field({ "spear", 0, -30 })
        ahead.section = 2
        level.safeFor = 0
        Driver.step()
        level:strike()
        level:alert(ahead.x, ahead.y, 10)
        assert(not ahead.awake, "he noticed")
    end },
    { "a circle, hit or miss, is noticed up to 40 px outside the ring", function()
        local level = open(5.0, 4.1)
        local cx, cy = level:center()
        local inner = { x = cx + level.RADIUS + 37, y = cy, kind = "spear", section = 1, stunned = 0, reload = 1000 }
        local outer = { x = cx + level.RADIUS + 44, y = cy, kind = "spear", section = 1, stunned = 0, reload = 1000 }
        level.enemies = { inner, outer }
        level:strike() -- nobody inside: a miss
        assert(level.killed == 0 and inner.awake and not outer.awake, "wrong men noticed")
        inner.awake = nil
        table.insert(level.enemies, { x = cx, y = cy, kind = "spear", section = 1, stunned = 0, reload = 1000 })
        level:strike() -- a hit
        assert(level.killed == 1 and inner.awake and not outer.awake, "a hit went unheard")
    end },
    { "a keg blast is noticed within 120 px", function()
        local level, inner, outer = field({ "spear", 115, -100 }, { "spear", 125, -100 })
        level.breakables = {}
        level:explode(level.x, level.y - 100, 99)
        assert(inner.awake and not outer.awake, "wrong men noticed")
    end },
    { "riding into an unaware man does not hurt then, but he notices, and his touch hurts after a moment", function()
        local level, enemy = field({ "spear", 5, 0 })
        -- Behind the horse's back, as it were: nothing lets him see it first
        level.safeFor = 0
        Driver.step()
        assert(Driver.life(level) == 6 and enemy.awake, "hurt at once, or not noticed")
        Driver.wait(0.4)
        assert(Driver.life(level) == 6, "no fair moment")
        for _ = 1, 40 do
            enemy.x, enemy.y = level.x + 5, level.y
            Driver.step()
        end
        assert(Driver.life(level) == 5, "his touch never hurt")
    end },
    { "far off for 5 s he forgets: a ? for 1 s, then he drifts where he is", function()
        local level = open(5.0, 4.1)
        level.breakables = {}
        local enemy = noticedMan(level, 0, -140)
        enemy.kind = nil -- so that he stands
        Driver.wait(4.8)
        assert(enemy.awake and not enemy.lost, "too soon")
        Driver.wait(0.4)
        assert(enemy.lost, "no ?")
        local x, y = enemy.x, enemy.y
        Driver.wait(0.5)
        assert(enemy.awake and enemy.x == x and enemy.y == y, "he did not stop")
        level.y = enemy.y + 100 -- nearer, but not within 90
        Driver.wait(0.7)
        assert(not enemy.awake and not enemy.lost, "he did not forget")
        assert(enemy.home[1] == x and math.abs(enemy.home[2] - y) < 1, "his patch is not where he is")
        enemy.kind = "spear"
        Driver.wait(2)
        assert(far(enemy, { x = x, y = y }) > 3, "he stands still")
    end },
    { "within 90 px during the ? he is active again, and coming near in time starts the count again", function()
        local level = open(5.0, 4.1)
        level.breakables = {}
        local enemy = noticedMan(level, 0, -140)
        enemy.kind = nil
        Driver.wait(5.2)
        assert(enemy.lost, "no ?")
        level.y = enemy.y + 85
        Driver.step()
        assert(enemy.awake and not enemy.lost and enemy.gone == 0, "not active again")
        level.y = enemy.y + 140
        Driver.wait(4)
        level.y = enemy.y + 120
        Driver.wait(0.2)
        level.y = enemy.y + 140
        Driver.wait(4)
        assert(not enemy.lost, "the count did not start again")
    end },
    { "a sprung ambusher who forgets drifts like the rest", function()
        local level = open(9.0, 4.1)
        local hidden
        for _, enemy in ipairs(level.enemies) do
            if enemy.hiding and enemy.section == 2 and not hidden then hidden = enemy end
        end
        level.enemies = { hidden }
        level.x, level.y = hidden.x - 60, hidden.y + (hidden.y < level.y and 40 or -40)
        Driver.waitUntil("him to spring", 3, function() return hidden.awake end)
        level.x, level.y = hidden.x - 420, Map.start[2]
        Driver.waitUntil("him to forget", 9, function() return not hidden.awake end)
        local x, y = hidden.x, hidden.y
        Driver.wait(3)
        assert(math.abs(hidden.x - x) + math.abs(hidden.y - y) > 3, "he stands still")
    end },
    { "a man left behind drifts after the horse, arrives unaware, and must notice it again", function()
        local level = open(12.6, 4.1)
        local x, y = Map.at(10.4, 3.4)
        local enemy = { x = x, y = y, kind = "spear", section = 2, home = { x, y }, stunned = 0, reload = 1000 }
        level.enemies = { enemy }
        level.x, level.y = Map.at(13.4, 6.0)
        Driver.waitUntil("him to arrive", 40, function() return enemy.section == 3 end)
        assert(not enemy.awake, "he arrived already aware")
        assert(enemy.home[1] > Map.sections[3].west + 16, "his patch is at the fence")
        level.x, level.y = enemy.x, enemy.y - 40
        Driver.step()
        assert(enemy.awake, "he did not notice")
    end },
    { "at most two spearmen, two gunners, one thrower and one horseman attack at once", function()
        local level = open(19.0, 4.1)
        level.breakables, level.enemies = {}, {}
        level:follow(1)
        for _, kind in ipairs({ "spear", "gun", "pot", "horse" }) do
            for i = 1, 4 do
                local a = i * 1.5 + #level.enemies
                local r = kind == "spear" and 30 or kind == "horse" and 100 or 80
                local enemy = man(level, kind, math.cos(a) * r, math.sin(a) * r)
                enemy.awake, enemy.sees, enemy.reload, enemy.rest = true, true, 0, 0
                table.insert(level.enemies, enemy)
            end
        end
        local most = {}
        for _ = 1, 600 do
            Driver.step()
            local now = { spear = 0, gun = 0, pot = 0, horse = 0 }
            for _, enemy in ipairs(level.enemies) do
                if enemy.aiming or enemy.thrust or enemy.charge then now[enemy.kind] = now[enemy.kind] + 1 end
            end
            for kind, count in pairs(now) do most[kind] = math.max(most[kind] or 0, count) end
        end
        assert(most.spear == 2 and most.gun == 2 and most.pot == 1 and most.horse == 1,
            string.format("%d %d %d %d", most.spear, most.gun, most.pot, most.horse))
    end },
    { "the Level Map counts the men at each place and draws them all", function()
        local level = open()
        local counts = level:counts()
        assert(table.concat(counts, " ") == "6 14 8 8 13 11", table.concat(counts, " "))
        level:overview()
        table.remove(level.enemies)
        local total = 0
        for _, count in ipairs(level:counts()) do total = total + count end
        assert(total == 59 and level:left() == 59, "wrong total")
    end },
}
