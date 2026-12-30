-- Alerted men spread out round the horse: no three or more stay within 30 px of each other for longer than 2 s
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")

local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

local function open(ux, uy, hx, hy)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    love.math.setRandomSeed(7)
    level.safeFor = 1e6
    level:startAt(ux, uy)
    level.x, level.y = Map.at(hx, hy)
    level.enemies, level.shots, level.pots = {}, {}, {}
    level:follow(1)
    return level
end

local KINDS = { "spear", "spear", "gun", "spear", "pot", "spear" }
local function add(level, ux, uy, kind, section)
    local x, y = Map.at(ux, uy)
    assert(Map.canStand(x, y), "no standing at " .. ux .. ", " .. uy)
    local man = { x = x, y = y, kind = kind or KINDS[#level.enemies % #KINDS + 1], section = section or level.section,
        home = { x, y }, awake = true, sees = true, reload = 1, stunned = 0, phase = #level.enemies }
    table.insert(level.enemies, man)
    return man
end

-- Run for `seconds` and return the longest any man had two or more others within 30 px, and the share of the time
local function run(level, seconds, name, move)
    local streak, longest, grouped, all = {}, 0, 0, 0
    local speed = 0
    for frame = 1, seconds * 60 do
        if move then move(level, frame / 60) end
        local before = {}
        for i, man in ipairs(level.enemies) do before[i] = { x = man.x, y = man.y, dash = man.thrust } end
        level.shots, level.pots, level.clouds = {}, {}, {}
        Driver.step()
        local men = {}
        for i, man in ipairs(level.enemies) do
            if before[i] and not (man.thrust or before[i].dash or man.entering) then
                speed = math.max(speed, far(man, before[i]) * 60)
            end
            if not level:waiting(man) and not level:shutOut(man) then men[#men + 1] = man end
        end
        for _, man in ipairs(men) do
            local near = 0
            for _, other in ipairs(men) do
                if other ~= man and far(man, other) < 30 then near = near + 1 end
            end
            all = all + 1
            if near >= 2 then
                grouped = grouped + 1
                streak[man] = (streak[man] or 0) + 1 / 60
                longest = math.max(longest, streak[man])
            else
                streak[man] = 0
            end
        end
    end
    io.stdout:write(string.format("      %s: longest %.2f s, %.1f%% of the time, fastest %.0f px/s\n", name, longest,
        100 * grouped / all, speed))
    assert(longest <= 2, name .. ": three or more together for " .. longest .. " s")
    assert(speed < 50, name .. ": " .. speed .. " px/s")
end

return {
    { "in the open, coming from one side and then with the horse circling", function()
        local level = open(4.9, 4.1, 4.9, 4.1)
        for i = 0, 7 do add(level, 5.55 + 0.19 * (i % 2), 3.3 + 0.23 * i) end
        local x, y = level.x, level.y
        run(level, 12, "open", function(l, t)
            local a = math.max(0, t - 5) * 2
            l.x, l.y = x - 38 + 38 * math.cos(a), y + 38 * math.sin(a)
        end)
    end },
    { "at a fence end, as in An's picture", function()
        -- The horse west of the middle fence, the men behind the end of its north half
        local level = open(5.6, 4.1, 5.6, 4.9)
        for i, at in ipairs({ { 6.55, 4.9 }, { 6.5, 5.2 }, { 6.75, 5.05 }, { 6.6, 4.65 }, { 6.9, 4.75 }, { 7.0, 5.2 } }) do
            add(level, at[1], at[2])
        end
        run(level, 12, "fence end")
    end },
    { "through a gap after the horse", function()
        local level = open(12.3, 3.6, 12.3, 3.6)
        for i = 0, 5 do add(level, 10.6 - 0.25 * (i % 2), 2.7 + 0.3 * i, "spear", 2) end
        for i = 1, #level.enemies do level.enemies[i].kind = KINDS[i] end
        run(level, 14, "gap")
    end },
    { "in the shut fort, with followers coming in", function()
        local level = open(30.9, 4.1, 28.6, 4.1)
        level:shutFort(1)
        for i = 0, 3 do add(level, 26.3 - 0.2 * i, 4.0 + 0.2 * (i % 2), i < 3 and "spear" or "gun", 5) end
        for _, at in ipairs({ { 30.6, 4.1 }, { 30.8, 4.6 }, { 30.8, 3.6 }, { 31.4, 4.3 }, { 31.4, 3.8 } }) do
            add(level, at[1], at[2])
        end
        run(level, 20, "fort")
    end },
}
