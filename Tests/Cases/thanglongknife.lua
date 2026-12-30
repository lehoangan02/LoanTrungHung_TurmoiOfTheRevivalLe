-- The weapon a man shows when touching him hurts the horse (a spearman's lowered spear, the others' knife), and the
-- touch that hurts
local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1000
    level:startAt(5.0, 4.1)
    level.enemies, level.shots, level.pots, level.breakables = {}, {}, {}, {}
    return level
end

-- A man in the horse's section, at `x, y`, in one of the states: unaware, grace (just bumped), noticed, lost (the ?),
-- stunned, or hidden in a bush
local function man(level, kind, state, x, y)
    local enemy = { x = x, y = y, kind = kind, section = level.section, home = { x, y }, reload = 1000, stunned = 0,
        rest = 1000 }
    if kind == "captain" then enemy.facing, enemy.heading, enemy.armor, enemy.beat, enemy.pause, enemy.broke = -1, math.pi, 3, 3, 1000, {} end
    if state == "grace" then enemy.awake, enemy.sees, enemy.grace = true, true, 0.5
    elseif state == "noticed" then enemy.awake, enemy.sees, enemy.grace = true, true, 0
    elseif state == "lost" then enemy.awake, enemy.sees, enemy.grace, enemy.lost, enemy.gone = true, true, 0, true, 0.5
    elseif state == "stunned" then enemy.awake, enemy.sees, enemy.grace, enemy.stunned = true, true, 0, 1
    elseif state == "bush" then enemy.hiding, enemy.awake, enemy.grace = {}, true, 0
    end
    return enemy
end

local KINDS = { "spear", "gun", "pot", "captain" }
local HURTS = { unaware = false, grace = false, noticed = true, lost = true, stunned = false, bush = false }
local ORDER = { "unaware", "grace", "noticed", "lost", "stunned", "bush" }

return {
    { "a man shows his weapon exactly when his touch hurts: once noticed, not in grace, not stunned, never in a bush", function()
        local level = open()
        for _, kind in ipairs(KINDS) do
            for _, state in ipairs(ORDER) do
                local enemy = man(level, kind, state, level.x + 40, level.y)
                assert(level:touchHurts(enemy) == HURTS[state], kind .. " " .. state .. " says " .. tostring(level:touchHurts(enemy)))
            end
        end
    end },
    { "a horseman never hurts by touch, whatever his state", function()
        local level = open()
        for _, state in ipairs(ORDER) do
            local enemy = man(level, "horse", state, level.x + 40, level.y)
            assert(not level:touchHurts(enemy), "a horseman hurts by touch when " .. state)
        end
    end },
    { "the knife or spear moves out over 0.15 s once touching hurts, and not before", function()
        local level = open()
        local unaware = man(level, "spear", "unaware", level.x + 40, level.y)
        assert(level:knifeAmount(unaware) == nil, "a knife on an unaware man")
        local enemy = man(level, "spear", "noticed", level.x + 40, level.y)
        assert(level:knifeAmount(enemy) == 0, "the knife is out at once")
        Driver.wait(0.2)
        assert(level:knifeAmount(enemy) == 1, "the knife is not all the way out")
        enemy.stunned = 1
        assert(level:knifeAmount(enemy) == nil, "a stunned man still holds a knife")
    end },
    { "the horse on a man loses a heart exactly when touchHurts says so, for every kind and state", function()
        for _, kind in ipairs(KINDS) do
            for _, state in ipairs(ORDER) do
                local level = open()
                local enemy = man(level, kind, state, level.x, level.y)
                level.enemies = { enemy }
                level.x, level.y = enemy.x, enemy.y
                local expected = level:touchHurts(enemy)
                local before = Driver.life(level)
                level.safeFor = 0
                Driver.step()
                local lost = before - Driver.life(level)
                assert(lost == (expected and 1 or 0), kind .. " " .. state .. " lost " .. lost .. " hearts")
            end
        end
        local level = open()
        for _, state in ipairs(ORDER) do
            local enemy = man(level, "horse", state, level.x, level.y)
            level.enemies = { enemy }
            level.safeFor = 0
            local before = Driver.life(level)
            Driver.step()
            assert(Driver.life(level) == before, "a horseman in " .. state .. " cost a heart")
        end
    end },
}
