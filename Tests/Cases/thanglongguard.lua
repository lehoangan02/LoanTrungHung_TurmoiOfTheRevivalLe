-- The rear guards of Thăng Long: who fights when, the barred gaps, and how the men on foot attack
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")

local function open(ux, uy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1000
    if ux then level:startAt(ux, uy) end
    return level
end

-- One man of the section the horse is in, already fighting, and nobody else
local function only(level, kind, x, y)
    local man = { x = x, y = y, kind = kind, section = level.section, post = { x, y }, awake = true, sees = true, reload = 0, stunned = 0 }
    level.enemies, level.shots, level.pots = { man }, {}, {}
    return man
end

return {
    { "thirty men in all, and those ahead wait until the horse rides into their section", function()
        local level = open()
        assert(#level.enemies == 30, #level.enemies .. " men")
        level:startAt(5.9, 4.1) -- close to the next section, but not in it
        Driver.wait(4)
        for _, enemy in ipairs(level.enemies) do
            assert(enemy.section == 1 or not enemy.awake, "a man of section " .. enemy.section .. " woke")
            assert(enemy.section == 1 or enemy.x > Map.sections[2].west, "someone came forward")
        end
        level.x, level.y = Map.at(6.8, 4.1)
        Driver.wait(0.5)
        local awake = 0
        for _, enemy in ipairs(level.enemies) do if enemy.section == 2 and enemy.awake then awake = awake + 1 end end
        assert(awake >= 3, "only " .. awake .. " fight")
    end },
    { "an ambush shakes its bush first, then springs out", function()
        for _, at in ipairs({ { 2, 9.4 }, { 3, 12.4 }, { 4, 15.9 }, { 5, 19.3 } }) do
            local level = open(at[2], 4.1)
            local man
            for _, enemy in ipairs(level.enemies) do
                if enemy.hiding and enemy.section == at[1] and not man then man = enemy end
            end
            assert(man, "nobody hides in section " .. at[1])
            assert(Map.canRide(man.x, man.y, {}), "his bush is inside something")
            level.enemies = { man }
            level.x, level.y = man.x - 10, man.y + (man.y < level.y and 60 or -60)
            Driver.waitUntil("the leaves", 0.5, function() return man.rustle end)
            Driver.wait(0.5)
            assert(man.hiding and man.hiding.shake > 0, "no warning")
            Driver.waitUntil("him to spring out", 1, function() return not man.hiding end)
            local x, y = man.x, man.y
            Driver.wait(2)
            assert(math.abs(man.x - x) + math.abs(man.y - y) > 8, "he is stuck in his bush in section " .. at[1])
        end
    end },
    { "stakes bar each gap behind the horse, once he lets go, and a lap does not break them", function()
        for number = 2, 5 do
            local level = open()
            level.enemies = { level.enemies[#level.enemies] }
            local section = Map.sections[number]
            level.x, level.y = section.entry[1], section.entry[2]
            level.riding = true
            level:enterSections()
            assert(not level.barred[number], "barred in the middle of a ride")
            level.riding = false
            level:enterSections()
            assert(level.section == number and level.barred[number], "not barred")
            level.aim = math.pi
            level:strike()
            for y = section.bar.y, section.bar.y + section.bar.h, 5 do
                assert(not Map.canRide(section.west, y, level.breakables), "a way back through gap " .. number)
            end
        end
    end },
    { "men left alive follow the horse through the barred gaps, and nobody gets stuck", function()
        for number = 3, 5 do
            local level = open()
            local kept = {}
            for _, enemy in ipairs(level.enemies) do if enemy.section < number then table.insert(kept, enemy) end end
            level.enemies = kept
            level.x, level.y = Map.sections[number].entry[1] + 30, Map.sections[number].entry[2]
            Driver.waitUntil("everyone to reach section " .. number, 60, function()
                for _, enemy in ipairs(level.enemies) do if enemy.section < number then return false end end
                return true
            end)
            assert(#level.enemies == #kept, "someone vanished")
        end
    end },
    { "a man whose way is blocked goes round the lone fence", function()
        local level = open(8.2, 4.1)
        local man = only(level, "spear", Map.at(9.7, 4.1))
        man.sees, man.reload = nil, 1000
        Driver.waitUntil("him to come round", 25, function()
            return (man.x - level.x) ^ 2 + (man.y - level.y) ^ 2 < 45 ^ 2
        end)
    end },
    { "a spearman warns, then lunges at a horse that stands still, and rests", function()
        local level = open(5.2, 3.0)
        local man = only(level, "spear", level.x + 70, level.y)
        level.safeFor = 0
        Driver.waitUntil("the warning", 6, function() return man.aiming end)
        assert(level.hearts == 3, "hurt without warning")
        Driver.wait(0.7)
        assert(level.hearts == 3 and man.aiming, "too quick")
        Driver.waitUntil("the wound", 0.5, function() return level.hearts == 2 end)
        Driver.waitUntil("his rest", 0.5, function() return (man.rest or 0) > 1 end)
    end },
    { "a lunge misses a horse that moves after he locks his aim, and he gives up on one that is gone", function()
        for _, away in ipairs({ 25, 80 }) do
            local level = open(5.2, 3.0)
            local man = only(level, "spear", level.x + 30, level.y)
            level.safeFor = 0
            Driver.waitUntil("the lock", 3, function() return man.aiming and man.aiming < 0.19 end)
            level.y = level.y - away
            local lunged = false
            for _ = 1, 40 do
                Driver.step()
                lunged = lunged or man.thrust
            end
            assert(level.hearts == 3, "hit at " .. away)
            assert((lunged and true or false) == (away == 25), "wrong choice at " .. away)
        end
    end },
    { "a lap ridden at an easy pace beats a lone spearman", function()
        local level = open(4.8, 4.1) -- a whole ring fits here
        local cx, cy = level:center()
        local man = only(level, "spear", cx, cy)
        level.safeFor = 0
        Driver.hold("f")
        Driver.holdUntil("k", "the kill", 4, function() return level.killed == 1 end)
        Driver.release("f")
        assert(level.hearts == 3, "he was wounded on the way round")
    end },
    { "no more than two spearmen attack at once", function()
        local level = open(5.2, 3.0)
        only(level, "spear", level.x + 30, level.y)
        for i = 1, 5 do
            local a = i * math.pi / 3
            local man = { x = level.x + math.cos(a) * 30, y = level.y + math.sin(a) * 30, kind = "spear", section = 1, awake = true,
                sees = true, reload = 0, stunned = 0 }
            man.post = { man.x, man.y }
            table.insert(level.enemies, man)
        end
        local most = 0
        for _ = 1, 400 do
            Driver.step()
            most = math.max(most, level:aiming("spear"))
        end
        assert(most == 2, most .. " at once")
    end },
    { "the gun turns to the horse, locks, and the shot goes where it points", function()
        local level = open(5.2, 3.0)
        local man = only(level, "gun", level.x + 80, level.y - 20)
        Driver.waitUntil("the lock", 3, function() return man.aiming and man.aiming < 0.2 end)
        local barrel = man.barrel
        local toHorse = math.atan2(level.y - man.y, level.x - man.x)
        assert(math.abs(math.sin(barrel - toHorse)) < 0.05, "it points elsewhere")
        level.y = level.y + 50
        Driver.waitUntil("the shot", 1, function() return level.shots[1] end)
        local shot = level.shots[1]
        assert(man.barrel == barrel, "it moved after the lock")
        assert(math.abs(math.sin(math.atan2(shot.vy, shot.vx) - barrel)) < 0.01, "the shot went elsewhere")
    end },
    { "gunners and throwers back away from a horse close by", function()
        for _, kind in ipairs({ "gun", "pot" }) do
            local level = open(5.0, 4.1)
            local man = only(level, kind, level.x + 35, level.y)
            man.reload = 1000
            Driver.wait(1.5)
            assert(man.x - level.x > 48, kind .. " stayed at " .. man.x - level.x)
        end
    end },
    { "caltrops stop a man who chases the horse, once", function()
        local level = open(20.0, 4.0)
        local patch = Map.patches[2]
        local man = only(level, "spear", patch.x + 45, patch.y)
        man.reload = 1000
        level.x, level.y = patch.x - 60, patch.y
        Driver.waitUntil("him to step on them", 8, function() return man.stunned > 0 end)
        local x = man.x
        Driver.wait(1)
        assert(man.x == x, "he walked on")
        Driver.waitUntil("him to come out", 12, function() return not Map.patchAt(man.x, man.y) end)
    end },
    { "horsemen take turns", function()
        local level = open(19.0, 4.1)
        local charged = false
        for _ = 1, 600 do
            Driver.step()
            local coming = 0
            for _, enemy in ipairs(level.enemies) do
                if enemy.kind == "horse" and (enemy.charge or enemy.aiming) then coming = coming + 1 end
                charged = charged or enemy.charge
            end
            assert(coming <= 1, "two at once")
        end
        assert(charged, "nobody charged")
    end },
}
