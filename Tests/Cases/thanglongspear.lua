-- The spearman: what he holds, and his dash
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Art = require("Game.Levels.ThangLong.Art")

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.safeFor = 1e6
    level:startAt(5.4, 4.1)
    level.enemies, level.shots, level.pots, level.breakables = {}, {}, {}, {}
    return level
end

-- One fighting man `dx, dy` from the horse, and nobody else
local function only(level, kind, dx, dy)
    local man = { x = level.x + dx, y = level.y + dy, kind = kind, section = level.section, awake = true, sees = true,
        reload = 0, stunned = 0, home = { level.x + dx, level.y + dy } }
    level.enemies = { man }
    return man
end

local function far(x1, y1, x2, y2) return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2) end

return {
    { "a spear is lowered exactly while touching him hurts, and no spearman ever shows a knife", function()
        local level = open()
        local states = {
            unaware = {}, grace = { awake = true, grace = 0.5 }, noticed = { awake = true },
            lost = { awake = true, lost = 1 }, stunned = { awake = true, stunned = 1 }, waiting = { awake = true },
        }
        for name, state in pairs(states) do
            for _, kind in ipairs({ "spear", false }) do
                local man = only(level, kind or nil, 40, 0)
                man.awake, man.grace, man.lost, man.stunned = state.awake, state.grace, state.lost, state.stunned or 0
                level.shut = name == "waiting"
                if level.shut then man.section = 0 end
                local shown = Art.weapon(man, level:knifeAmount(man))
                assert(shown == (level:touchHurts(man) and "low" or "upright"), name .. " shows " .. tostring(shown))
                level.shut = false
            end
        end
        local man = only(level, "spear", 40, 0)
        man.aiming, man.heading = 0.3, math.pi
        assert(Art.weapon(man, 1) == "warn", "no warning pose")
        man.aiming, man.thrust = nil, 0.1
        assert(Art.weapon(man, 1) == "dash", "no dash pose")
    end },
    { "the knives are 5 px for a gunner and a thrower, 7 px for the captain", function()
        local level = open()
        for kind, long in pairs({ gun = 5, pot = 5, captain = 7 }) do
            local what, length = Art.weapon(only(level, kind, 40, 0), 1)
            assert(what == "knife" and length == long, kind .. " " .. tostring(what) .. " " .. tostring(length))
        end
    end },
    { "he stands 0.6 s with his direction fixed, dashes 35 px in a straight line, then rests 1.2 s", function()
        local level = open()
        local man = only(level, "spear", 50, 0)
        Driver.step()
        assert(man.aiming, "no warning")
        local x, y, heading = man.x, man.y, man.heading
        level.y = level.y + 30 -- the horse leaves at once: he must not turn after it
        local warned = 0
        while man.aiming do
            Driver.step()
            warned = warned + 1 / 60
            assert(man.x == x and man.y == y or man.thrust, "he walked during the warning")
            assert(man.heading == heading, "he turned")
        end
        assert(math.abs(warned - 0.6) < 0.035, "warned " .. warned)
        assert(man.thrust, "no dash")
        local dash = 0
        while man.thrust do
            Driver.step()
            dash = dash + 1 / 60
            assert(math.abs((man.x - x) * math.sin(heading) - (man.y - y) * math.cos(heading)) < 0.01, "not straight")
        end
        assert(math.abs(far(man.x, man.y, x, y) - 35) < 0.01, "dashed " .. far(man.x, man.y, x, y))
        assert(dash > 0.2 and dash < 0.25, "took " .. dash)
        assert(math.abs(man.rest - 1.2) < 0.02, "rests " .. man.rest)
        local at = man.x
        Driver.wait(1.1)
        assert(man.x == at and man.rest > 0, "no rest")
    end },
    { "the dash and the spear reach a horse that stays put, from as far as he starts", function()
        for _, from in ipairs({ 24, 38, 48, 53.5 }) do
            for k = 0, 7 do
                local level = open()
                local man = only(level, "spear", from * math.cos(k * math.pi / 4), from * math.sin(k * math.pi / 4))
                level.safeFor = 0
                Driver.wait(1)
                assert(Driver.life(level) == 5, "missed from " .. from .. " at " .. k .. ", " .. level.hearts .. " hearts")
            end
        end
    end },
    { "a horse that rides on is missed", function()
        for _, from in ipairs({ 38, 53.5 }) do
            for _, way in ipairs({ { 0, 1 }, { 0, -1 }, { -1, 0 } }) do
                local level = open()
                local man = only(level, "spear", from, 0)
                level.safeFor = 0
                local dashed = false
                for _ = 1, 60 do
                    level.x, level.y = level.x + way[1] * 60 / 60, level.y + way[2] * 60 / 60
                    Driver.step()
                    dashed = dashed or man.thrust ~= nil
                    man.reload = 9
                end
                assert(Driver.life(level) == 6, "hit from " .. from)
            end
        end
    end },
    { "something solid stops the dash short", function()
        local level = open()
        local man = only(level, "spear", 50, 0)
        Driver.step()
        local door = { kind = "door", x = man.x - 24, y = man.y - 30, w = 8, h = 60, shut = 1 }
        table.insert(level.breakables, door)
        level.changes = level.changes + 1
        Driver.wait(1)
        assert(man.x >= door.x + door.w + 6 and man.x < door.x + door.w + 10, "stopped at " .. man.x - door.x)
    end },
}
